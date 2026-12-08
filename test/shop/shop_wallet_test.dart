import 'package:flutter_test/flutter_test.dart';
import 'package:piaraku/data/repositories/game_clock_repository_impl.dart';
import 'package:piaraku/data/repositories/inventory_repository_impl.dart';
import 'package:piaraku/data/repositories/shop_repository_impl.dart';
import 'package:piaraku/data/repositories/wallet_repository_impl.dart';
import 'package:piaraku/data/services/shop_service.dart';
import 'package:piaraku/data/services/storage_service.dart';
import 'package:piaraku/dependencies.dart';
import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/shop_item.dart';
import 'package:piaraku/domain/use_cases/pets/claim_allowance_use_case.dart';
import 'package:piaraku/domain/use_cases/shop/buy_item_use_case.dart';
import 'package:piaraku/domain/use_cases/shop/sell_item_use_case.dart';
import 'package:piaraku/ui/shop/viewmodels/shop_view_model.dart';
import 'package:piaraku/ui/shop/viewmodels/wallet_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late StorageService storageService;
  late WalletRepositoryImpl walletRepo;
  late InventoryRepositoryImpl inventoryRepo;
  late ShopRepositoryImpl shopRepo;
  late GameClockRepositoryImpl clockRepo;
  late BuyItemUseCase buyUseCase;
  late SellItemUseCase sellUseCase;
  late ClaimAllowanceUseCase claimAllowanceUseCase;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storageService = StorageService(prefs);
    walletRepo = WalletRepositoryImpl(storageService);
    inventoryRepo = InventoryRepositoryImpl(storageService);
    shopRepo = ShopRepositoryImpl(ShopService(failureRate: 0.0));
    clockRepo = GameClockRepositoryImpl(storageService);

    await walletRepo.init();
    await inventoryRepo.init();
    await clockRepo.init();

    final deps = await assembleDependencies(storageService: storageService);

    buyUseCase = BuyItemUseCase(
      shopRepository: shopRepo,
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
    );
    sellUseCase = SellItemUseCase(
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
    );
    claimAllowanceUseCase = ClaimAllowanceUseCase(
      gameClockRepository: clockRepo,
      walletRepository: walletRepo,
      achievementEvaluator: deps.achievementEvaluator,
    );
  });

  group('Kondisi Awal & Transaksi Toko (FR-TKO)', () {
    test('Saldo awal 100 koin dan tas awal berisi 2 Biskuit di jam ke-0', () {
      expect(walletRepo.balance, 100);
      expect(inventoryRepo.totalItemCount, 2);
      expect(inventoryRepo.getItem('biskuit')?.quantity, 2);
      expect(inventoryRepo.getItem('biskuit')?.acquiredHours, [0, 0]);
    });

    test(
      'Beli item mengurangi koin, menambah tas, dan mencatat transaksi',
      () async {
        const ikan = ShopItem(
          id: 'ikan',
          name: 'Ikan Bakar',
          price: 25,
          type: ShopItemType.food,
          hungerRestore: 35,
        );

        await buyUseCase.execute(ikan, 2, currentHour: 3);

        expect(walletRepo.balance, 50);
        expect(inventoryRepo.totalItemCount, 4);
        expect(inventoryRepo.getItem('ikan')?.quantity, 2);
        expect(
          walletRepo.getTransactions().first.description,
          GameRules.txBuy('Ikan Bakar', 2),
        );
        expect(walletRepo.getTransactions().first.amount, -50);
      },
    );

    test('Jual item memberikan 50% harga beli dibulatkan ke bawah', () async {
      const ikan = ShopItem(
        id: 'ikan',
        name: 'Ikan Bakar',
        price: 25,
        type: ShopItemType.food,
        hungerRestore: 35,
      );
      await buyUseCase.execute(ikan, 1, currentHour: 1);
      await sellUseCase.execute('ikan', currentHour: 2);

      expect(walletRepo.balance, 87);
      expect(inventoryRepo.hasItem('ikan'), isFalse);
    });

    test(
      'Gagal membeli jika Bola sudah dimiliki atau kapasitas tas > 10',
      () async {
        const bola = ShopItem(
          id: 'bola',
          name: 'Bola',
          price: 30,
          type: ShopItemType.toy,
        );
        const biskuit = ShopItem(
          id: 'biskuit',
          name: 'Biskuit',
          price: 10,
          type: ShopItemType.food,
          hungerRestore: 15,
        );

        await buyUseCase.execute(bola, 1, currentHour: 1);
        expect(
          () => buyUseCase.execute(bola, 1, currentHour: 2),
          throwsA(isA<StateError>()),
        );

        await buyUseCase.execute(biskuit, 5, currentHour: 2);
        await buyUseCase.execute(biskuit, 2, currentHour: 3);
        expect(inventoryRepo.totalItemCount, 10);

        expect(
          () => buyUseCase.execute(biskuit, 1, currentHour: 4),
          throwsA(isA<StateError>()),
        );
      },
    );
  });

  group('Twist TW-05: FIFO & Kedaluwarsa Biskuit 48 Jam', () {
    test('Biskuit basi di jam ke-48 dihapus dan tidak bisa dijual', () async {
      const biskuit = ShopItem(
        id: 'biskuit',
        name: 'Biskuit',
        price: 10,
        type: ShopItemType.food,
        hungerRestore: 15,
      );
      await buyUseCase.execute(biskuit, 1, currentHour: 10);

      expect(
        () => sellUseCase.execute('biskuit', currentHour: 48),
        throwsA(isA<StateError>()),
      );

      await inventoryRepo.removeExpiredItems(48);
      expect(inventoryRepo.getItem('biskuit')?.quantity, 1);
      expect(inventoryRepo.getItem('biskuit')?.acquiredHours, [10]);
    });
  });

  group('Twist TW-09: Uang Saku Harian & Streak', () {
    test(
      'Mulai Hari 2 (jam 24) dapat 20 koin, Hari 3 beruntun dapat 25 koin',
      () async {
        await claimAllowanceUseCase.execute();
        expect(walletRepo.balance, 100);

        await clockRepo.setHour(24);
        await claimAllowanceUseCase.execute();
        expect(walletRepo.balance, 120);

        await clockRepo.setHour(48);
        await claimAllowanceUseCase.execute();
        expect(walletRepo.balance, 145);
      },
    );
  });

  group('ViewModel Integration', () {
    test(
      'ShopViewModel dan WalletViewModel sinkron dengan repository',
      () async {
        final shopVm = ShopViewModel(
          shopRepository: shopRepo,
          inventoryRepository: inventoryRepo,
          walletRepository: walletRepo,
          gameClockRepository: clockRepo,
          buyItemUseCase: buyUseCase,
          sellItemUseCase: sellUseCase,
        );
        final walletVm = WalletViewModel(
          walletRepository: walletRepo,
          gameClockRepository: clockRepo,
          claimAllowanceUseCase: claimAllowanceUseCase,
        );

        await shopVm.loadCatalog();
        expect(shopVm.state.catalog.length, 5);

        await clockRepo.setHour(24);
        await walletVm.claimAllowance();
        expect(walletVm.state.balance, 120);

        shopVm.dispose();
        walletVm.dispose();
      },
    );
  });
}
