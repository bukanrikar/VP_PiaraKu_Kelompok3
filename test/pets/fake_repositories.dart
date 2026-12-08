import 'dart:async';

import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/achievement.dart';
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

class FakePetRepository implements PetRepository {
  FakePetRepository({List<Pet>? initialPets, this._hasStarted = true})
      : _pets = List.of(initialPets ?? const []),
        _selectedPetId =
            (initialPets != null && initialPets.isNotEmpty)
                ? initialPets.first.id
                : null;

  final _petsController = StreamController<List<Pet>>.broadcast();
  final _selectedController = StreamController<String?>.broadcast();
  final _startedController = StreamController<bool>.broadcast();

  List<Pet> _pets;
  String? _selectedPetId;
  bool _hasStarted;

  @override
  Future<void> init() async {}

  @override
  List<Pet> getPets() => List.unmodifiable(_pets);

  @override
  Stream<List<Pet>> watchPets() => _petsController.stream;

  @override
  bool get hasStartedGame => _hasStarted;

  @override
  Stream<bool> watchHasStartedGame() => _startedController.stream;

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Stream<String?> watchSelectedPetId() => _selectedController.stream;

  @override
  Future<void> selectPet(String petId) async {
    _selectedPetId = petId;
    _selectedController.add(_selectedPetId);
  }

  @override
  Future<void> savePets(List<Pet> pets) async {
    _pets = List.of(pets);
    if (_pets.isNotEmpty && !_hasStarted) {
      _hasStarted = true;
      _startedController.add(true);
    }
    if (_selectedPetId == null || !_pets.any((p) => p.id == _selectedPetId)) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
      _selectedController.add(_selectedPetId);
    }
    _petsController.add(getPets());
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets = [..._pets, pet];
    _hasStarted = true;
    _selectedPetId ??= pet.id;
    _startedController.add(true);
    _selectedController.add(_selectedPetId);
    _petsController.add(getPets());
  }

  @override
  Future<void> updatePet(Pet pet) async {
    _pets = [for (final p in _pets) p.id == pet.id ? pet : p];
    _petsController.add(getPets());
  }

  @override
  Future<void> removePet(String petId) async {
    _pets = _pets.where((p) => p.id != petId).toList();
    if (_selectedPetId == petId) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
      _selectedController.add(_selectedPetId);
    }
    _petsController.add(getPets());
  }
}

class FakeGameClockRepository implements GameClockRepository {
  FakeGameClockRepository({int initialHour = 0})
      : _state = GameClockState(currentHour: initialHour);

  final _hourController = StreamController<int>.broadcast();
  final _stateController = StreamController<GameClockState>.broadcast();
  GameClockState _state;

  @override
  Future<void> init() async {}

  @override
  int get currentHour => _state.currentHour;

  @override
  int get currentDay => _state.currentDay;

  @override
  GameClockState get state => _state;

  @override
  Stream<int> watchCurrentHour() => _hourController.stream;

  @override
  Stream<GameClockState> watchState() => _stateController.stream;

  @override
  Future<void> setHour(int hour) async {
    _state = _state.copyWith(currentHour: hour);
    _hourController.add(hour);
    _stateController.add(_state);
  }

  @override
  Future<void> recordAllowanceClaimed(int day, int newStreak) async {
    _state = _state.copyWith(
      lastAllowanceClaimedDay: day,
      allowanceStreak: newStreak,
    );
    _stateController.add(_state);
  }
}

class FakeInventoryRepository implements InventoryRepository {
  FakeInventoryRepository({List<InventoryItem>? initialItems})
      : _items = List.of(
          initialItems ??
              [
                InventoryItem(
                  itemId: GameRules.itemIdBiskuit,
                  name: GameRules.itemNameBiskuit,
                  type: ShopItemType.food,
                  price: GameRules.priceBiskuit,
                  quantity: GameRules.initialBiskuitCount,
                  acquiredHours: List.filled(
                    GameRules.initialBiskuitCount,
                    GameRules.initialHour,
                  ),
                ),
              ],
        );

  final _controller = StreamController<List<InventoryItem>>.broadcast();
  List<InventoryItem> _items;

  @override
  Future<void> init() async {}

  @override
  List<InventoryItem> getInventory() => List.unmodifiable(_items);

  @override
  Stream<List<InventoryItem>> watchInventory() => _controller.stream;

  @override
  int get totalItemCount =>
      _items.fold<int>(0, (sum, item) => sum + item.quantity);

  @override
  bool hasItem(String itemId) =>
      _items.any((item) => item.itemId == itemId && item.quantity > 0);

  @override
  InventoryItem? getItem(String itemId) {
    for (final item in _items) {
      if (item.itemId == itemId) return item;
    }
    return null;
  }

  @override
  Future<void> addItem(ShopItem item, int quantity, int acquiredAtHour) async {
    final existing = getItem(item.id);
    if (existing == null) {
      _items = [
        ..._items,
        InventoryItem(
          itemId: item.id,
          name: item.name,
          type: item.type,
          price: item.price,
          quantity: quantity,
          acquiredHours: List.filled(quantity, acquiredAtHour),
        ),
      ];
    } else {
      _items = [
        for (final entry in _items)
          entry.itemId == item.id
              ? entry.copyWith(
                  quantity: entry.quantity + quantity,
                  acquiredHours: [
                    ...entry.acquiredHours,
                    ...List.filled(quantity, acquiredAtHour),
                  ],
                )
              : entry,
      ];
    }
    _controller.add(getInventory());
  }

  @override
  Future<void> consumeItem(String itemId, {int quantity = 1}) async {
    final next = <InventoryItem>[];
    for (final item in _items) {
      if (item.itemId != itemId) {
        next.add(item);
        continue;
      }
      final remaining = item.quantity - quantity;
      if (remaining > 0) {
        next.add(
          item.copyWith(
            quantity: remaining,
            acquiredHours: item.acquiredHours.sublist(quantity),
          ),
        );
      }
    }
    _items = next;
    _controller.add(getInventory());
  }

  @override
  Future<void> removeExpiredItems(int currentHour) async {
    final next = <InventoryItem>[];
    for (final item in _items) {
      if (item.itemId != GameRules.itemIdBiskuit) {
        next.add(item);
        continue;
      }
      final validHours = item.acquiredHours
          .where((h) => currentHour - h < GameRules.biskuitExpiryHours)
          .toList();
      if (validHours.isNotEmpty) {
        next.add(
          item.copyWith(
            quantity: validHours.length,
            acquiredHours: validHours,
          ),
        );
      }
    }
    _items = next;
    _controller.add(getInventory());
  }
}

class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({int initialAdjustment = 0}) {
    if (initialAdjustment != 0) {
      _transactions.add(
        WalletTransaction(
          id: 'init',
          hour: 0,
          amount: initialAdjustment,
          description: 'Init',
        ),
      );
    }
  }

  final _balanceController = StreamController<int>.broadcast();
  final _txController = StreamController<List<WalletTransaction>>.broadcast();
  final List<WalletTransaction> _transactions = [];

  @override
  Future<void> init() async {}

  @override
  int get balance =>
      GameRules.initialCoins +
      _transactions.fold<int>(0, (sum, tx) => sum + tx.amount);

  @override
  Stream<int> watchBalance() => _balanceController.stream;

  @override
  List<WalletTransaction> getTransactions() =>
      List.unmodifiable(_transactions.reversed);

  @override
  Stream<List<WalletTransaction>> watchTransactions() => _txController.stream;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    if (balance + amount < 0) {
      throw const InsufficientCoinsException();
    }
    _transactions.add(
      WalletTransaction(
        id: 'tx_${_transactions.length + 1}',
        hour: hour,
        amount: amount,
        description: description,
      ),
    );
    _balanceController.add(balance);
    _txController.add(getTransactions());
  }
}

class FakeExpeditionRepository implements ExpeditionRepository {
  FakeExpeditionRepository({List<Expedition>? active})
      : _active = List.of(active ?? const []);

  final _activeController = StreamController<List<Expedition>>.broadcast();
  final _rewardController = StreamController<List<PendingReward>>.broadcast();

  List<Expedition> _active;
  final List<PendingReward> _pending = [];

  @override
  Future<void> init() async {}

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => const [];

  @override
  List<Expedition> getActiveExpeditions() => List.unmodifiable(_active);

  @override
  Stream<List<Expedition>> watchActiveExpeditions() =>
      _activeController.stream;

  @override
  List<PendingReward> getPendingRewards() => List.unmodifiable(_pending);

  @override
  Stream<List<PendingReward>> watchPendingRewards() => _rewardController.stream;

  @override
  int get claimedRewardsCount => 0;

  @override
  Future<void> addExpedition(Expedition expedition) async {
    _active = [..._active, expedition];
    _activeController.add(getActiveExpeditions());
  }

  @override
  Future<List<Expedition>> completeFinishedExpeditions(int currentHour) async {
    final completed =
        _active.where((e) => e.endHour <= currentHour).toList();
    if (completed.isEmpty) return const [];

    _active = _active.where((e) => e.endHour > currentHour).toList();
    for (final exp in completed) {
      _pending.add(
        PendingReward(
          id: 'rew_${exp.id}',
          expeditionId: exp.id,
          petId: exp.petId,
          petName: exp.petName,
          destinationId: exp.destinationId,
          destinationName: exp.destinationName,
          completedAtHour: currentHour,
        ),
      );
    }
    _activeController.add(getActiveExpeditions());
    _rewardController.add(getPendingRewards());
    return completed;
  }

  @override
  Future<Map<String, dynamic>> claimReward(String pendingRewardId) async =>
      const {};
}

class FakeAchievementEvaluator implements AchievementEvaluator {
  int petFedCalls = 0;
  int medicineHealCalls = 0;
  int adoptedCalls = 0;
  int? lastAdoptedTotalPets;
  int clockAdvancedCalls = 0;
  int balanceChangedCalls = 0;

  @override
  Future<void> onBalanceChanged() async {
    balanceChangedCalls++;
  }

  @override
  Future<void> onClockAdvanced({required List<Pet> pets}) async {
    clockAdvancedCalls++;
  }

  @override
  Future<void> onExpeditionRewardClaimed() async {}

  @override
  Future<void> onPetAdopted({required int totalPets}) async {
    adoptedCalls++;
    lastAdoptedTotalPets = totalPets;
  }

  @override
  Future<void> onPetFed({
    required Pet updatedPet,
    required bool gaveMedicineToSickPet,
  }) async {
    petFedCalls++;
    if (gaveMedicineToSickPet) {
      medicineHealCalls++;
    }
  }
}

class FakeAchievementRepository implements AchievementRepository {
  final _listController = StreamController<List<Achievement>>.broadcast();
  final _unlockController = StreamController<Achievement>.broadcast();

  @override
  Future<void> init() async {}

  @override
  List<Achievement> getAchievements() => const [];

  @override
  Stream<List<Achievement>> watchAchievements() => _listController.stream;

  @override
  Stream<Achievement> watchNewlyUnlocked() => _unlockController.stream;

  @override
  Future<Achievement?> unlockAchievement(String achievementId, int hour) async =>
      null;
}
