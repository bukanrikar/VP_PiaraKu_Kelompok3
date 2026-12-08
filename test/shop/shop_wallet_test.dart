import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:piaraku/data/repositories/inventory_repository_impl.dart';
import 'package:piaraku/data/repositories/shop_repository_impl.dart';
import 'package:piaraku/data/repositories/wallet_repository_impl.dart';
import 'package:piaraku/data/services/shop_service.dart';
import 'package:piaraku/data/services/storage_service.dart';
import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/shop_item.dart';
import 'package:piaraku/domain/use_cases/shop/buy_item_use_case.dart';
import 'package:piaraku/domain/use_cases/shop/claim_allowance_use_case.dart';
import 'package:piaraku/domain/use_cases/shop/sell_item_use_case.dart';
import 'package:piaraku/ui/shop/viewmodels/shop_view_model.dart';
import 'package:piaraku/ui/shop/viewmodels/wallet_view_model.dart';

void main() {
  late StorageService storageService;
  late WalletRepositoryImpl walletRepo;
  late InventoryRepositoryImpl inventoryRepo;
  late ShopRepositoryImpl shopRepo;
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

    buyUseCase = BuyItemUseCase(
      shopRepository: shopRepo,
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
    );
    sellUseCase = SellItemUseCase(
      inventoryRepository: inventoryRepo,
      walletRepository: walletRepo,
    );
    claimAllowanceUseCase = ClaimAllowanceUseCase(walletRepo);
  });

  group('Kondisi Awal & Transaksi Toko (FR-TKO)', () {
    test('Saldo awal 100 koin dan tas awal berisi 2 Biskuit di jam ke-0', () {
      expect(walletRepo.balance, 100);
      expect(inventoryRepo.totalCount, 2);
      expect(inventoryRepo.countOf('biskuit'), 2);
      expect(inventoryRepo.items.first.acquiredHour, 0);
    });

    test(
      'Beli item mengurangi koin, menambah tas, dan mencatat transaksi',
      () async {
        const ikan = ShopItem(
          id: 'ikan',
          name: 'Ikan Bakar',
          price: 25,
          type: 'food',
          hunger: 35,
        );

        await buyUseCase.execute(ikan, 2, currentHour: 3);

        expect(walletRepo.balance, 50);
        expect(inventoryRepo.totalCount, 4);
        expect(inventoryRepo.countOf('ikan'), 2);
        expect(
          walletRepo.recentTransactions.first.description,
          'Beli Ikan Bakar ×2',
        );
        expect(walletRepo.recentTransactions.first.amount, -50);
      },
    );

    test('Jual item memberikan 50% harga beli dibulatkan ke bawah', () async {
      const ikan = ShopItem(
        id: 'ikan',
        name: 'Ikan Bakar',
        price: 25,
        type: 'food',
        hunger: 35,
      );
      await buyUseCase.execute(ikan, 1, currentHour: 1);

      final ikanInBag = inventoryRepo.items.firstWhere(
        (e) => e.itemId == 'ikan',
      );
      await sellUseCase.execute(ikanInBag, currentHour: 2);

      // 100 - 25 + 12 = 87
      expect(walletRepo.balance, 87);
      expect(inventoryRepo.countOf('ikan'), 0);
    });

    test(
      'Gagal membeli jika koin tidak cukup atau Bola lebih dari 1',
      () async {
        const bola = ShopItem(id: 'bola', name: 'Bola', price: 30, type: 'toy');
        const obat = ShopItem(
          id: 'obat',
          name: 'Obat',
          price: 40,
          type: 'medicine',
        );

        await buyUseCase.execute(bola, 1, currentHour: 1);
        expect(
          () => buyUseCase.execute(bola, 1, currentHour: 2),
          throwsA(isA<StateError>()),
        );

        // Sisa koin 70, beli 2 Obat (80) harus gagal
        expect(
          () => buyUseCase.execute(obat, 2, currentHour: 2),
          throwsA(isA<StateError>()),
        );
        expect(walletRepo.balance, 70);
      },
    );

    test('Gagal membeli jika kapasitas tas melebihi 10 item', () async {
      const biskuit = ShopItem(
        id: 'biskuit',
        name: 'Biskuit',
        price: 10,
        type: 'food',
        hunger: 15,
      );

      // Tas awal 2 + 5 + 3 = 10
      await buyUseCase.execute(biskuit, 5, currentHour: 1);
      await buyUseCase.execute(biskuit, 3, currentHour: 2);
      expect(inventoryRepo.totalCount, 10);

      expect(
        () => buyUseCase.execute(biskuit, 1, currentHour: 3),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('Twist TW-05: FIFO & Kedaluwarsa Biskuit 48 Jam', () {
    test('Biskuit yang masuk lebih awal dijual duluan (FIFO) dan basi di jam ke-48', () async {
      const biskuit = ShopItem(
        id: 'biskuit',
        name: 'Biskuit',
        price: 10,
        type: 'food',
        hunger: 15,
      );
      // Beli 1 biskuit baru di jam ke-10
      await buyUseCase.execute(biskuit, 1, currentHour: 10);

      // Di jam ke-48, 2 biskuit awal (acquiredHour: 0) basi, yang jam ke-10 masih segar
      final oldBatch = inventoryRepo.items.first;
      expect(oldBatch.acquiredHour, 0);
      expect(oldBatch.isExpiredAt(48), isTrue);
      expect(
        () => sellUseCase.execute(oldBatch, currentHour: 48),
        throwsA(isA<StateError>()),
      );

      final removed = await inventoryRepo.removeExpiredBiscuits(48);
      expect(removed, 2);
      expect(inventoryRepo.countOf('biskuit'), 1);
      expect(inventoryRepo.items.first.acquiredHour, 10);
    });
  });

  group('Twist TW-09: Uang Saku Harian & Streak', () {
    test('Klaim hari ke-0 dapat 20 koin, hari ke-1 berturut-turut dapat 25 koin, bolong 1 hari reset ke 20', () async {
      final day0Reward = await claimAllowanceUseCase.execute(currentHour: 2);
      expect(day0Reward, 20);
      expect(walletRepo.balance, 120);

      // Klaim ulang di hari yang sama (jam ke-15 masih hari ke-0) harus ditolak
      expect(
        () => claimAllowanceUseCase.execute(currentHour: 15),
        throwsA(isA<StateError>()),
      );

      // Hari berikutnya (jam ke-25 = hari ke-1) streak naik jadi 2 (+5 bonus)
      final day1Reward = await claimAllowanceUseCase.execute(currentHour: 25);
      expect(day1Reward, 25);
      expect(walletRepo.balance, 145);

      // Bolong hari ke-2, langsung ke hari ke-3 (jam ke-73) -> streak reset jadi 20 koin
      final day3Reward = await claimAllowanceUseCase.execute(currentHour: 73);
      expect(day3Reward, 20);
      expect(walletRepo.balance, 165);
    });
  });

  group('ViewModel & Error Mapping', () {
    test(
      'ShopViewModel menerjemahkan error server menjadi pesan Bahasa Indonesia',
      () async {
        final failingShopRepo = ShopRepositoryImpl(
          ShopService(failureRate: 1.0),
        );
        final vm = ShopViewModel(
          shopRepository: failingShopRepo,
          inventoryRepository: inventoryRepo,
          walletRepository: walletRepo,
          buyItemUseCase: buyUseCase,
          sellItemUseCase: sellUseCase,
        );

        await vm.loadCatalog();
        expect(vm.state.errorMessage, GameRules.errShopUnavailable);
        vm.dispose();
      },
    );

    test('WalletViewModel sinkron saat klaim uang saku berhasil', () async {
      final vm = WalletViewModel(
        walletRepository: walletRepo,
        claimAllowanceUseCase: claimAllowanceUseCase,
        initialHour: 0,
      );

      await vm.claimAllowance();
      expect(vm.state.balance, 120);
      expect(vm.state.canClaimAllowance, isFalse);
      expect(vm.state.currentStreak, 1);
      vm.dispose();
    });
  });
}
