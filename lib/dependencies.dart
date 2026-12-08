import 'dart:async';

import 'package:flutter/material.dart';

import 'data/services/storage_service.dart';
import 'domain/constants/game_rules.dart';
import 'domain/models/achievement.dart';
import 'domain/models/expedition.dart';
import 'domain/models/inventory_item.dart';
import 'domain/models/pending_reward.dart';
import 'domain/models/pet.dart';
import 'domain/models/shop_item.dart';
import 'domain/models/wallet_transaction.dart';
import 'domain/repositories/achievement_repository.dart';
import 'domain/repositories/expedition_repository.dart';
import 'domain/repositories/game_clock_repository.dart';
import 'domain/repositories/inventory_repository.dart';
import 'domain/repositories/pet_repository.dart';
import 'domain/repositories/shop_repository.dart';
import 'domain/repositories/wallet_repository.dart';
import 'ui/shared/app_shell_view_model.dart';
import 'ui/shared/main_shell_screen.dart';

/// Singleton dependency container assembling all layers (NFR-ARS-04).
/// Each repository has exactly one instance for the whole app.
class AppDependencies {
  const AppDependencies({
    required this.storageService,
    required this.petRepository,
    required this.gameClockRepository,
    required this.shopRepository,
    required this.inventoryRepository,
    required this.walletRepository,
    required this.expeditionRepository,
    required this.achievementRepository,
    required this.achievementEvaluator,
    required this.appShellViewModel,
    required this.firstNameScreenBuilder,
    required this.petsTabBuilder,
    required this.shopTabBuilder,
    required this.expeditionsTabBuilder,
    required this.achievementsTabBuilder,
    required this.walletScreenBuilder,
  });

  final StorageService storageService;
  final PetRepository petRepository;
  final GameClockRepository gameClockRepository;
  final ShopRepository shopRepository;
  final InventoryRepository inventoryRepository;
  final WalletRepository walletRepository;
  final ExpeditionRepository expeditionRepository;
  final AchievementRepository achievementRepository;
  final AchievementEvaluator achievementEvaluator;
  final AppShellViewModel appShellViewModel;

  final WidgetBuilder firstNameScreenBuilder;
  final WidgetBuilder petsTabBuilder;
  final WidgetBuilder shopTabBuilder;
  final WidgetBuilder expeditionsTabBuilder;
  final WidgetBuilder achievementsTabBuilder;
  final WidgetBuilder walletScreenBuilder;

  Widget buildRootScreen() {
    return MainShellScreen(
      viewModel: appShellViewModel,
      firstNameScreenBuilder: firstNameScreenBuilder,
      petsTabBuilder: petsTabBuilder,
      shopTabBuilder: shopTabBuilder,
      expeditionsTabBuilder: expeditionsTabBuilder,
      achievementsTabBuilder: achievementsTabBuilder,
      walletScreenBuilder: walletScreenBuilder,
    );
  }
}

class ModuleARepositories {
  const ModuleARepositories({
    required this.petRepository,
    required this.gameClockRepository,
  });

  final PetRepository petRepository;
  final GameClockRepository gameClockRepository;
}

class ModuleBRepositories {
  const ModuleBRepositories({
    required this.shopRepository,
    required this.inventoryRepository,
    required this.walletRepository,
  });

  final ShopRepository shopRepository;
  final InventoryRepository inventoryRepository;
  final WalletRepository walletRepository;
}

class ModuleCRepositories {
  const ModuleCRepositories({
    required this.expeditionRepository,
    required this.achievementRepository,
  });

  final ExpeditionRepository expeditionRepository;
  final AchievementRepository achievementRepository;
}

class ModuleAUi {
  const ModuleAUi({
    required this.firstNameScreenBuilder,
    required this.petsTabBuilder,
  });

  final WidgetBuilder firstNameScreenBuilder;
  final WidgetBuilder petsTabBuilder;
}

class ModuleBUi {
  const ModuleBUi({
    required this.shopTabBuilder,
    required this.walletScreenBuilder,
  });

  final WidgetBuilder shopTabBuilder;
  final WidgetBuilder walletScreenBuilder;
}

class ModuleCUi {
  const ModuleCUi({
    required this.expeditionsTabBuilder,
    required this.achievementsTabBuilder,
  });

  final WidgetBuilder expeditionsTabBuilder;
  final WidgetBuilder achievementsTabBuilder;
}

// ---------------------------------------------------------------------------
// Module A (Anggota A — Peliharaan & Waktu)
// ---------------------------------------------------------------------------

ModuleARepositories registerModuleARepositories(StorageService storage) {
  return ModuleARepositories(
    petRepository: _StubPetRepository(),
    gameClockRepository: _StubGameClockRepository(),
  );
}

ModuleAUi registerModuleA({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  return ModuleAUi(
    firstNameScreenBuilder: (_) => const _ModulePlaceholderScreen(
      title: 'Nama Peliharaan Pertama',
      subtitle: 'Modul A (UI-01) belum diimplementasikan.',
    ),
    petsTabBuilder: (_) => const _ModulePlaceholderScreen(
      title: 'Peliharaan',
      subtitle: 'Modul A (UI-02) belum diimplementasikan.',
    ),
  );
}

// ---------------------------------------------------------------------------
// Module B (Anggota B — Toko & Dompet)
// ---------------------------------------------------------------------------

ModuleBRepositories registerModuleBRepositories(StorageService storage) {
  return ModuleBRepositories(
    shopRepository: _StubShopRepository(),
    inventoryRepository: _StubInventoryRepository(),
    walletRepository: _StubWalletRepository(),
  );
}

ModuleBUi registerModuleB({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  return ModuleBUi(
    shopTabBuilder: (_) => const _ModulePlaceholderScreen(
      title: 'Toko',
      subtitle: 'Modul B (UI-03) dikerjakan oleh Anggota B.',
    ),
    walletScreenBuilder: (_) => Scaffold(
      appBar: AppBar(title: const Text('Dompet')),
      body: const _ModulePlaceholderScreen(
        title: 'Dompet',
        subtitle: 'Modul B (UI-04) dikerjakan oleh Anggota B.',
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Module C (Anggota C — Ekspedisi & Pencapaian)
// ---------------------------------------------------------------------------

ModuleCRepositories registerModuleCRepositories(StorageService storage) {
  return ModuleCRepositories(
    expeditionRepository: _StubExpeditionRepository(),
    achievementRepository: _StubAchievementRepository(),
  );
}

AchievementEvaluator registerAchievementEvaluator({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
}) {
  return const _NoOpAchievementEvaluator();
}

ModuleCUi registerModuleC({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  return ModuleCUi(
    expeditionsTabBuilder: (_) => const _ModulePlaceholderScreen(
      title: 'Ekspedisi',
      subtitle: 'Modul C (UI-05) dikerjakan oleh Anggota C.',
    ),
    achievementsTabBuilder: (_) => const _ModulePlaceholderScreen(
      title: 'Pencapaian',
      subtitle: 'Modul C (UI-06) dikerjakan oleh Anggota C.',
    ),
  );
}

// ---------------------------------------------------------------------------
// Assembly
// ---------------------------------------------------------------------------

Future<AppDependencies> assembleDependencies({
  StorageService? storageService,
}) async {
  final storage = storageService ?? StorageService();
  await storage.init();

  final moduleA = registerModuleARepositories(storage);
  final moduleB = registerModuleBRepositories(storage);
  final moduleC = registerModuleCRepositories(storage);

  await Future.wait([
    moduleA.petRepository.init(),
    moduleA.gameClockRepository.init(),
    moduleB.inventoryRepository.init(),
    moduleB.walletRepository.init(),
    moduleC.expeditionRepository.init(),
    moduleC.achievementRepository.init(),
  ]);

  final achievementEvaluator = registerAchievementEvaluator(
    moduleA: moduleA,
    moduleB: moduleB,
    moduleC: moduleC,
  );

  final moduleAUi = registerModuleA(
    moduleA: moduleA,
    moduleB: moduleB,
    moduleC: moduleC,
    achievementEvaluator: achievementEvaluator,
  );
  final moduleBUi = registerModuleB(
    moduleA: moduleA,
    moduleB: moduleB,
    moduleC: moduleC,
    achievementEvaluator: achievementEvaluator,
  );
  final moduleCUi = registerModuleC(
    moduleA: moduleA,
    moduleB: moduleB,
    moduleC: moduleC,
    achievementEvaluator: achievementEvaluator,
  );

  final appShellViewModel = AppShellViewModel(
    walletRepository: moduleB.walletRepository,
    gameClockRepository: moduleA.gameClockRepository,
    achievementRepository: moduleC.achievementRepository,
    petRepository: moduleA.petRepository,
  );

  return AppDependencies(
    storageService: storage,
    petRepository: moduleA.petRepository,
    gameClockRepository: moduleA.gameClockRepository,
    shopRepository: moduleB.shopRepository,
    inventoryRepository: moduleB.inventoryRepository,
    walletRepository: moduleB.walletRepository,
    expeditionRepository: moduleC.expeditionRepository,
    achievementRepository: moduleC.achievementRepository,
    achievementEvaluator: achievementEvaluator,
    appShellViewModel: appShellViewModel,
    firstNameScreenBuilder: moduleAUi.firstNameScreenBuilder,
    petsTabBuilder: moduleAUi.petsTabBuilder,
    shopTabBuilder: moduleBUi.shopTabBuilder,
    expeditionsTabBuilder: moduleCUi.expeditionsTabBuilder,
    achievementsTabBuilder: moduleCUi.achievementsTabBuilder,
    walletScreenBuilder: moduleBUi.walletScreenBuilder,
  );
}

// ---------------------------------------------------------------------------
// Day 1 Placeholder Stubs (replaced as each member implements their module)
// ---------------------------------------------------------------------------

class _ModulePlaceholderScreen extends StatelessWidget {
  const _ModulePlaceholderScreen({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _StubPetRepository implements PetRepository {
  final _petsController = StreamController<List<Pet>>.broadcast();
  final _selectedController = StreamController<String?>.broadcast();
  final _startedController = StreamController<bool>.broadcast();
  List<Pet> _pets = [];
  String? _selectedId;
  bool _hasStarted = false;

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
  String? get selectedPetId => _selectedId;

  @override
  Stream<String?> watchSelectedPetId() => _selectedController.stream;

  @override
  Future<void> selectPet(String petId) async {
    _selectedId = petId;
    _selectedController.add(_selectedId);
  }

  @override
  Future<void> savePets(List<Pet> pets) async {
    _pets = List.of(pets);
    if (_pets.isNotEmpty) {
      _hasStarted = true;
      _startedController.add(true);
    }
    _petsController.add(getPets());
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets = [..._pets, pet];
    _hasStarted = true;
    _selectedId ??= pet.id;
    _startedController.add(true);
    _selectedController.add(_selectedId);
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
    if (_selectedId == petId) {
      _selectedId = _pets.isEmpty ? null : _pets.first.id;
      _selectedController.add(_selectedId);
    }
    _petsController.add(getPets());
  }
}

class _StubGameClockRepository implements GameClockRepository {
  final _hourController = StreamController<int>.broadcast();
  final _stateController = StreamController<GameClockState>.broadcast();
  GameClockState _state =
      const GameClockState(currentHour: GameRules.initialHour);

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
    _hourController.add(_state.currentHour);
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

class _StubShopRepository implements ShopRepository {
  @override
  Future<List<ShopItem>> fetchCatalog() async => [];

  @override
  Future<void> purchase(String itemId, int quantity) async {}
}

class _StubInventoryRepository implements InventoryRepository {
  final _controller = StreamController<List<InventoryItem>>.broadcast();
  List<InventoryItem> _items = [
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
  ];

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
      final updatedHours = [
        ...existing.acquiredHours,
        ...List.filled(quantity, acquiredAtHour),
      ];
      _items = [
        for (final entry in _items)
          entry.itemId == item.id
              ? entry.copyWith(
                  quantity: entry.quantity + quantity,
                  acquiredHours: updatedHours,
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
        final nextHours = item.acquiredHours.length > quantity
            ? item.acquiredHours.sublist(quantity)
            : List<int>.filled(remaining, GameRules.initialHour);
        next.add(item.copyWith(quantity: remaining, acquiredHours: nextHours));
      }
    }
    _items = next;
    _controller.add(getInventory());
  }

  @override
  Future<void> removeExpiredItems(int currentHour) async {
    final next = <InventoryItem>[];
    var changed = false;
    for (final item in _items) {
      if (item.itemId != GameRules.itemIdBiskuit) {
        next.add(item);
        continue;
      }
      final validHours = item.acquiredHours
          .where((h) => currentHour - h < GameRules.biskuitExpiryHours)
          .toList();
      if (validHours.length != item.acquiredHours.length) {
        changed = true;
      }
      if (validHours.isNotEmpty) {
        next.add(
          item.copyWith(
            quantity: validHours.length,
            acquiredHours: validHours,
          ),
        );
      }
    }
    if (changed) {
      _items = next;
      _controller.add(getInventory());
    }
  }
}

class _StubWalletRepository implements WalletRepository {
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

class _StubExpeditionRepository implements ExpeditionRepository {
  final _activeController = StreamController<List<Expedition>>.broadcast();
  final _rewardController = StreamController<List<PendingReward>>.broadcast();

  @override
  Future<void> init() async {}

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => [];

  @override
  List<Expedition> getActiveExpeditions() => const [];

  @override
  Stream<List<Expedition>> watchActiveExpeditions() =>
      _activeController.stream;

  @override
  List<PendingReward> getPendingRewards() => const [];

  @override
  Stream<List<PendingReward>> watchPendingRewards() => _rewardController.stream;

  @override
  int get claimedRewardsCount => 0;

  @override
  Future<void> addExpedition(Expedition expedition) async {}

  @override
  Future<List<Expedition>> completeFinishedExpeditions(int currentHour) async =>
      const [];

  @override
  Future<Map<String, dynamic>> claimReward(String pendingRewardId) async =>
      const {};
}

class _StubAchievementRepository implements AchievementRepository {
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

class _NoOpAchievementEvaluator implements AchievementEvaluator {
  const _NoOpAchievementEvaluator();

  @override
  Future<void> onBalanceChanged() async {}

  @override
  Future<void> onClockAdvanced({required List<Pet> pets}) async {}

  @override
  Future<void> onExpeditionRewardClaimed() async {}

  @override
  Future<void> onPetAdopted({required int totalPets}) async {}

  @override
  Future<void> onPetFed({
    required Pet updatedPet,
    required bool gaveMedicineToSickPet,
  }) async {}
}
