import 'package:flutter/material.dart';

import 'data/repositories/achievement_repository_impl.dart';
import 'data/repositories/expedition_repository_impl.dart';
import 'data/repositories/game_clock_repository_impl.dart';
import 'data/repositories/inventory_repository_impl.dart';
import 'data/repositories/pet_repository_impl.dart';
import 'data/repositories/shop_repository_impl.dart';
import 'data/repositories/wallet_repository_impl.dart';
import 'data/services/expedition_service.dart';
import 'data/services/storage_service.dart';
import 'domain/repositories/achievement_repository.dart';
import 'domain/repositories/expedition_repository.dart';
import 'domain/repositories/game_clock_repository.dart';
import 'domain/repositories/inventory_repository.dart';
import 'domain/repositories/pet_repository.dart';
import 'domain/repositories/shop_repository.dart';
import 'domain/repositories/wallet_repository.dart';
import 'domain/use_cases/expeditions/achievement_tracker.dart';
import 'domain/use_cases/expeditions/claim_reward_use_case.dart';
import 'domain/use_cases/expeditions/start_expedition_use_case.dart';
import 'domain/use_cases/pets/adopt_pet_use_case.dart';
import 'domain/use_cases/pets/advance_time_use_case.dart';
import 'domain/use_cases/pets/claim_allowance_use_case.dart';
import 'domain/use_cases/pets/feed_pet_use_case.dart';
import 'domain/use_cases/pets/play_pet_use_case.dart';
import 'domain/use_cases/pets/sleep_pet_use_case.dart';
import 'domain/use_cases/shop/buy_item_use_case.dart';
import 'domain/use_cases/shop/sell_item_use_case.dart';
import 'ui/pets/viewmodels/pet_view_model.dart';
import 'ui/pets/views/first_name_screen.dart';
import 'ui/pets/views/pet_screen.dart';
import 'ui/expeditions/views/achievement_screen.dart';
import 'ui/expeditions/views/expedition_screen.dart';
import 'ui/shared/app_shell_view_model.dart';
import 'ui/shared/main_shell_screen.dart';
import 'ui/shop/viewmodels/shop_view_model.dart';
import 'ui/shop/viewmodels/wallet_view_model.dart';
import 'ui/shop/views/shop_screen.dart';
import 'ui/shop/views/wallet_screen.dart';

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
    petRepository: PetRepositoryImpl(storage),
    gameClockRepository: GameClockRepositoryImpl(storage),
  );
}

ModuleAUi registerModuleA({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  final advanceTimeUseCase = AdvanceTimeUseCase(
    petRepository: moduleA.petRepository,
    gameClockRepository: moduleA.gameClockRepository,
    inventoryRepository: moduleB.inventoryRepository,
    expeditionRepository: moduleC.expeditionRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final feedPetUseCase = FeedPetUseCase(
    petRepository: moduleA.petRepository,
    inventoryRepository: moduleB.inventoryRepository,
    gameClockRepository: moduleA.gameClockRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final playPetUseCase = PlayPetUseCase(
    petRepository: moduleA.petRepository,
    inventoryRepository: moduleB.inventoryRepository,
    walletRepository: moduleB.walletRepository,
    gameClockRepository: moduleA.gameClockRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final sleepPetUseCase = SleepPetUseCase(
    advanceTimeUseCase: advanceTimeUseCase,
  );
  final adoptPetUseCase = AdoptPetUseCase(
    petRepository: moduleA.petRepository,
    walletRepository: moduleB.walletRepository,
    gameClockRepository: moduleA.gameClockRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final claimAllowanceUseCase = ClaimAllowanceUseCase(
    gameClockRepository: moduleA.gameClockRepository,
    walletRepository: moduleB.walletRepository,
    achievementEvaluator: achievementEvaluator,
  );

  final petViewModel = PetViewModel(
    petRepository: moduleA.petRepository,
    gameClockRepository: moduleA.gameClockRepository,
    inventoryRepository: moduleB.inventoryRepository,
    feedPetUseCase: feedPetUseCase,
    playPetUseCase: playPetUseCase,
    sleepPetUseCase: sleepPetUseCase,
    advanceTimeUseCase: advanceTimeUseCase,
    adoptPetUseCase: adoptPetUseCase,
    claimAllowanceUseCase: claimAllowanceUseCase,
  );

  return ModuleAUi(
    firstNameScreenBuilder: (_) => FirstNameScreen(viewModel: petViewModel),
    petsTabBuilder: (_) => PetScreen(viewModel: petViewModel),
  );
}

// ---------------------------------------------------------------------------
// Module B (Anggota B — Toko & Dompet)
// ---------------------------------------------------------------------------

ModuleBRepositories registerModuleBRepositories(StorageService storage) {
  return ModuleBRepositories(
    shopRepository: ShopRepositoryImpl(),
    inventoryRepository: InventoryRepositoryImpl(storage),
    walletRepository: WalletRepositoryImpl(storage),
  );
}

ModuleBUi registerModuleB({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  final buyItemUseCase = BuyItemUseCase(
    shopRepository: moduleB.shopRepository,
    inventoryRepository: moduleB.inventoryRepository,
    walletRepository: moduleB.walletRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final sellItemUseCase = SellItemUseCase(
    inventoryRepository: moduleB.inventoryRepository,
    walletRepository: moduleB.walletRepository,
    achievementEvaluator: achievementEvaluator,
  );
  final claimAllowanceUseCase = ClaimAllowanceUseCase(
    gameClockRepository: moduleA.gameClockRepository,
    walletRepository: moduleB.walletRepository,
    achievementEvaluator: achievementEvaluator,
  );

  final shopViewModel = ShopViewModel(
    shopRepository: moduleB.shopRepository,
    inventoryRepository: moduleB.inventoryRepository,
    walletRepository: moduleB.walletRepository,
    gameClockRepository: moduleA.gameClockRepository,
    buyItemUseCase: buyItemUseCase,
    sellItemUseCase: sellItemUseCase,
  );

  final walletViewModel = WalletViewModel(
    walletRepository: moduleB.walletRepository,
    gameClockRepository: moduleA.gameClockRepository,
    claimAllowanceUseCase: claimAllowanceUseCase,
  );

  return ModuleBUi(
    shopTabBuilder: (_) => ShopScreen(viewModel: shopViewModel),
    walletScreenBuilder: (_) => WalletScreen(viewModel: walletViewModel),
  );
}

// ---------------------------------------------------------------------------
// Module C (Anggota C — Ekspedisi & Pencapaian)
// ---------------------------------------------------------------------------

ModuleCRepositories registerModuleCRepositories(StorageService storage) {
  return ModuleCRepositories(
    expeditionRepository: ExpeditionRepositoryImpl(
      storageService: storage,
      expeditionService: ExpeditionService(),
    ),
    achievementRepository: AchievementRepositoryImpl(storageService: storage),
  );
}

AchievementEvaluator registerAchievementEvaluator({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
}) {
  return AchievementTracker(
    achievementRepository: moduleC.achievementRepository,
    expeditionRepository: moduleC.expeditionRepository,
    gameClockRepository: moduleA.gameClockRepository,
    walletRepository: moduleB.walletRepository,
  );
}

ModuleCUi registerModuleC({
  required ModuleARepositories moduleA,
  required ModuleBRepositories moduleB,
  required ModuleCRepositories moduleC,
  required AchievementEvaluator achievementEvaluator,
}) {
  final startExpeditionUseCase = StartExpeditionUseCase(
    petRepository: moduleA.petRepository,
    gameClockRepository: moduleA.gameClockRepository,
    expeditionRepository: moduleC.expeditionRepository,
  );
  final claimRewardUseCase = ClaimRewardUseCase(
    expeditionRepository: moduleC.expeditionRepository,
    walletRepository: moduleB.walletRepository,
    inventoryRepository: moduleB.inventoryRepository,
    gameClockRepository: moduleA.gameClockRepository,
    achievementEvaluator: achievementEvaluator,
  );
  return ModuleCUi(
    expeditionsTabBuilder: (_) => ExpeditionTab(
      expeditionRepository: moduleC.expeditionRepository,
      petRepository: moduleA.petRepository,
      gameClockRepository: moduleA.gameClockRepository,
      startExpeditionUseCase: startExpeditionUseCase,
      claimRewardUseCase: claimRewardUseCase,
    ),
    achievementsTabBuilder: (_) => AchievementTab(
      achievementRepository: moduleC.achievementRepository,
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
