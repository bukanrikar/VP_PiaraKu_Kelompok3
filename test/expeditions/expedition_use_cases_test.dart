import 'package:flutter_test/flutter_test.dart';
import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/expedition.dart';
import 'package:piaraku/domain/models/inventory_item.dart';
import 'package:piaraku/domain/models/pending_reward.dart';
import 'package:piaraku/domain/models/pet.dart';
import 'package:piaraku/domain/models/shop_item.dart';
import 'package:piaraku/domain/models/wallet_transaction.dart';
import 'package:piaraku/domain/repositories/achievement_repository.dart';
import 'package:piaraku/domain/repositories/expedition_repository.dart';
import 'package:piaraku/domain/repositories/game_clock_repository.dart';
import 'package:piaraku/domain/repositories/inventory_repository.dart';
import 'package:piaraku/domain/repositories/pet_repository.dart';
import 'package:piaraku/domain/repositories/wallet_repository.dart';
import 'package:piaraku/domain/use_cases/expeditions/claim_reward_use_case.dart';
import 'package:piaraku/domain/use_cases/expeditions/start_expedition_use_case.dart';

void main() {
  group('StartExpeditionUseCase', () {
    const taman = ExpeditionDestination(
      id: 'taman',
      name: 'Taman Kota',
      durationHours: 4,
      minEnergy: 40,
      energyCost: 30,
      minStage: PetStage.remaja,
      coinMin: 10,
      coinMax: 25,
    );
    const hutan = ExpeditionDestination(
      id: 'hutan',
      name: 'Hutan Bambu',
      durationHours: 8,
      minEnergy: 60,
      energyCost: 50,
      minStage: PetStage.dewasa,
      coinMin: 30,
      coinMax: 60,
    );

    test('updates pet energy and records a valid expedition', () async {
      final pets = _FakePetRepository([
        const Pet(id: 'pet-1', name: 'Milo', ageHours: 24, energy: 50),
      ]);
      final expeditions = _FakeExpeditionRepository();
      final clock = _FakeGameClockRepository(currentHour: 30);
      final useCase = StartExpeditionUseCase(
        petRepository: pets,
        gameClockRepository: clock,
        expeditionRepository: expeditions,
      );

      final result = await useCase(petId: 'pet-1', destination: taman);

      expect(result.startHour, 30);
      expect(result.endHour, 34);
      expect(expeditions.activeExpeditions, hasLength(1));
      expect(pets.getPets().single.energy, 20);
      expect(pets.getPets().single.expeditionEndHour, 34);
    });

    test('checks existing expedition before stage eligibility', () async {
      final pets = _FakePetRepository([
        const Pet(id: 'pet-1', name: 'Milo', expeditionEndHour: 10),
      ]);
      final useCase = StartExpeditionUseCase(
        petRepository: pets,
        gameClockRepository: _FakeGameClockRepository(),
        expeditionRepository: _FakeExpeditionRepository(),
      );

      await expectLater(
        useCase(petId: 'pet-1', destination: hutan),
        throwsA(
          isA<ExpeditionRuleException>().having(
            (error) => error.message,
            'message',
            GameRules.msgOnExpedition,
          ),
        ),
      );
    });

    test('rejects a pet below the destination stage', () async {
      final pets = _FakePetRepository([
        const Pet(id: 'pet-1', name: 'Milo', ageHours: 24, energy: 80),
      ]);
      final expeditions = _FakeExpeditionRepository();
      final useCase = StartExpeditionUseCase(
        petRepository: pets,
        gameClockRepository: _FakeGameClockRepository(),
        expeditionRepository: expeditions,
      );

      await expectLater(
        useCase(petId: 'pet-1', destination: hutan),
        throwsA(
          isA<ExpeditionRuleException>().having(
            (error) => error.message,
            'message',
            GameRules.msgNeedAdultStage,
          ),
        ),
      );
      expect(expeditions.activeExpeditions, isEmpty);
      expect(pets.getPets().single.energy, 80);
    });
  });

  group('ClaimRewardUseCase', () {
    const pending = PendingReward(
      id: 'reward-1',
      expeditionId: 'exp-1',
      petId: 'pet-1',
      petName: 'Milo',
      destinationId: 'taman',
      destinationName: 'Taman Kota',
      completedAtHour: 34,
    );

    test(
      'credits coins and adds a reward item to available inventory',
      () async {
        final expeditions = _FakeExpeditionRepository(
          pendingRewards: [pending],
          reward: const {'coins': 15, 'item': GameRules.itemIdBiskuit},
        );
        final wallet = _FakeWalletRepository();
        final inventory = _FakeInventoryRepository(totalItemCount: 2);
        final evaluator = _FakeAchievementEvaluator();
        final useCase = ClaimRewardUseCase(
          expeditionRepository: expeditions,
          walletRepository: wallet,
          inventoryRepository: inventory,
          gameClockRepository: _FakeGameClockRepository(currentHour: 40),
          achievementEvaluator: evaluator,
        );

        final result = await useCase(pendingRewardId: pending.id);

        expect(result.coins, 15);
        expect(result.itemId, GameRules.itemIdBiskuit);
        expect(result.itemConvertedToCoins, isFalse);
        expect(wallet.transactions, hasLength(1));
        expect(wallet.transactions.single.amount, 15);
        expect(
          wallet.transactions.single.description,
          GameRules.txExpeditionReward(pending.destinationName),
        );
        expect(inventory.addedItems, hasLength(1));
        expect(inventory.addedItems.single.item.id, GameRules.itemIdBiskuit);
        expect(inventory.addedItems.single.acquiredAtHour, 40);
        expect(expeditions.pendingRewards, isEmpty);
        expect(evaluator.balanceChanged, isTrue);
        expect(evaluator.expeditionRewardClaimed, isTrue);
      },
    );

    test(
      'converts an item reward to half-price coins when inventory is full',
      () async {
        final expeditions = _FakeExpeditionRepository(
          pendingRewards: [pending],
          reward: const {'coins': 15, 'item': GameRules.itemIdBiskuit},
        );
        final wallet = _FakeWalletRepository();
        final inventory = _FakeInventoryRepository(
          totalItemCount: GameRules.maxInventoryCapacity,
        );
        final useCase = ClaimRewardUseCase(
          expeditionRepository: expeditions,
          walletRepository: wallet,
          inventoryRepository: inventory,
          gameClockRepository: _FakeGameClockRepository(currentHour: 40),
          achievementEvaluator: _FakeAchievementEvaluator(),
        );

        final result = await useCase(pendingRewardId: pending.id);

        expect(result.itemConvertedToCoins, isTrue);
        expect(wallet.transactions, hasLength(2));
        expect(wallet.transactions.last.amount, 5);
        expect(
          wallet.transactions.last.description,
          GameRules.txExpeditionFullBag(),
        );
        expect(inventory.addedItems, isEmpty);
      },
    );

    test('keeps the reward pending and reports a retryable failure', () async {
      final expeditions = _FakeExpeditionRepository(
        pendingRewards: [pending],
        claimError: Exception('reward_failed'),
      );
      final wallet = _FakeWalletRepository();
      final inventory = _FakeInventoryRepository();
      final evaluator = _FakeAchievementEvaluator();
      final useCase = ClaimRewardUseCase(
        expeditionRepository: expeditions,
        walletRepository: wallet,
        inventoryRepository: inventory,
        gameClockRepository: _FakeGameClockRepository(),
        achievementEvaluator: evaluator,
      );

      await expectLater(
        useCase(pendingRewardId: pending.id),
        throwsA(
          isA<ClaimRewardException>().having(
            (error) => error.message,
            'message',
            GameRules.msgRewardFailed,
          ),
        ),
      );

      expect(expeditions.pendingRewards, hasLength(1));
      expect(wallet.transactions, isEmpty);
      expect(inventory.addedItems, isEmpty);
      expect(evaluator.balanceChanged, isFalse);
      expect(evaluator.expeditionRewardClaimed, isFalse);
    });
  });
}

class _FakePetRepository implements PetRepository {
  _FakePetRepository(List<Pet> pets) : _pets = List.of(pets);

  final List<Pet> _pets;
  String? _selectedPetId;

  @override
  Future<void> init() async {}

  @override
  List<Pet> getPets() => List.unmodifiable(_pets);

  @override
  Stream<List<Pet>> watchPets() => const Stream<List<Pet>>.empty();

  @override
  bool get hasStartedGame => _pets.isNotEmpty;

  @override
  Stream<bool> watchHasStartedGame() => const Stream<bool>.empty();

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Stream<String?> watchSelectedPetId() => const Stream<String?>.empty();

  @override
  Future<void> selectPet(String petId) async {
    _selectedPetId = petId;
  }

  @override
  Future<void> savePets(List<Pet> pets) async {
    _pets
      ..clear()
      ..addAll(pets);
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets.add(pet);
  }

  @override
  Future<void> updatePet(Pet pet) async {
    final index = _pets.indexWhere((current) => current.id == pet.id);
    if (index == -1) throw StateError('Pet ${pet.id} does not exist.');
    _pets[index] = pet;
  }

  @override
  Future<void> removePet(String petId) async {
    _pets.removeWhere((pet) => pet.id == petId);
  }
}

class _FakeGameClockRepository implements GameClockRepository {
  _FakeGameClockRepository({this.currentHour = GameRules.initialHour});

  @override
  int currentHour;

  @override
  int get currentDay => GameRules.dayFromHour(currentHour);

  @override
  GameClockState get state => GameClockState(currentHour: currentHour);

  @override
  Future<void> init() async {}

  @override
  Stream<int> watchCurrentHour() => const Stream<int>.empty();

  @override
  Stream<GameClockState> watchState() => const Stream<GameClockState>.empty();

  @override
  Future<void> setHour(int hour) async {
    currentHour = hour;
  }

  @override
  Future<void> recordAllowanceClaimed(int day, int newStreak) async {}
}

class _FakeExpeditionRepository implements ExpeditionRepository {
  _FakeExpeditionRepository({
    List<PendingReward> pendingRewards = const [],
    this.reward = const {'coins': 10, 'item': null},
    this.claimError,
  }) : _pendingRewards = List.of(pendingRewards);

  final List<Expedition> activeExpeditions = [];
  final List<PendingReward> _pendingRewards;
  final Map<String, dynamic> reward;
  final Exception? claimError;
  int _claimedRewardsCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => const [];

  @override
  List<Expedition> getActiveExpeditions() =>
      List.unmodifiable(activeExpeditions);

  @override
  Stream<List<Expedition>> watchActiveExpeditions() =>
      const Stream<List<Expedition>>.empty();

  @override
  List<PendingReward> getPendingRewards() => List.unmodifiable(_pendingRewards);

  List<PendingReward> get pendingRewards => getPendingRewards();

  @override
  Stream<List<PendingReward>> watchPendingRewards() =>
      const Stream<List<PendingReward>>.empty();

  @override
  int get claimedRewardsCount => _claimedRewardsCount;

  @override
  Future<void> addExpedition(Expedition expedition) async {
    activeExpeditions.add(expedition);
  }

  @override
  Future<List<Expedition>> completeFinishedExpeditions(int currentHour) async =>
      const [];

  @override
  Future<Map<String, dynamic>> claimReward(String pendingRewardId) async {
    if (claimError != null) throw claimError!;
    final index = _pendingRewards.indexWhere(
      (pending) => pending.id == pendingRewardId,
    );
    if (index == -1) {
      throw StateError('Pending reward $pendingRewardId does not exist.');
    }
    _pendingRewards.removeAt(index);
    _claimedRewardsCount++;
    return reward;
  }
}

class _FakeWalletRepository implements WalletRepository {
  final List<WalletTransaction> transactions = [];
  int _balance = GameRules.initialCoins;

  @override
  Future<void> init() async {}

  @override
  int get balance => _balance;

  @override
  Stream<int> watchBalance() => const Stream<int>.empty();

  @override
  List<WalletTransaction> getTransactions() => List.unmodifiable(transactions);

  @override
  Stream<List<WalletTransaction>> watchTransactions() =>
      const Stream<List<WalletTransaction>>.empty();

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    transactions.add(
      WalletTransaction(
        id: 'tx_${transactions.length + 1}',
        hour: hour,
        amount: amount,
        description: description,
      ),
    );
    _balance += amount;
  }
}

class _FakeInventoryRepository implements InventoryRepository {
  _FakeInventoryRepository({this.totalItemCount = 0});

  @override
  int totalItemCount;
  final List<({ShopItem item, int acquiredAtHour})> addedItems = [];

  @override
  Future<void> init() async {}

  @override
  Stream<List<InventoryItem>> watchInventory() =>
      const Stream<List<InventoryItem>>.empty();

  @override
  List<InventoryItem> getInventory() => const [];

  @override
  bool hasItem(String itemId) => false;

  @override
  InventoryItem? getItem(String itemId) => null;

  @override
  Future<void> addItem(ShopItem item, int quantity, int acquiredAtHour) async {
    addedItems.add((item: item, acquiredAtHour: acquiredAtHour));
    totalItemCount += quantity;
  }

  @override
  Future<void> consumeItem(String itemId, {int quantity = 1}) async {
    totalItemCount -= quantity;
  }

  @override
  Future<void> removeExpiredItems(int currentHour) async {}
}

class _FakeAchievementEvaluator implements AchievementEvaluator {
  bool expeditionRewardClaimed = false;
  bool balanceChanged = false;

  @override
  Future<void> onBalanceChanged() async {
    balanceChanged = true;
  }

  @override
  Future<void> onClockAdvanced({required List<Pet> pets}) async {}

  @override
  Future<void> onExpeditionRewardClaimed() async {
    expeditionRewardClaimed = true;
  }

  @override
  Future<void> onPetAdopted({required int totalPets}) async {}

  @override
  Future<void> onPetFed({
    required Pet updatedPet,
    required bool gaveMedicineToSickPet,
  }) async {}
}
