import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:piaraku/data/repositories/game_clock_repository_impl.dart';
import 'package:piaraku/data/repositories/pet_repository_impl.dart';
import 'package:piaraku/data/services/storage_service.dart';
import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/expedition.dart';
import 'package:piaraku/domain/models/inventory_item.dart';
import 'package:piaraku/domain/models/pet.dart';
import 'package:piaraku/domain/models/shop_item.dart';
import 'package:piaraku/domain/use_cases/pets/adopt_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/advance_time_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/claim_allowance_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/feed_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/play_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/sleep_pet_use_case.dart';
import 'fake_repositories.dart';

void main() {
  group('Module A Use Cases (Pets & Time)', () {
    test('TC-01: S0, Skip 1 hour 3 times -> Hour 3, Hunger 50, Lapar, Bayi',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository();
      final expRepo = FakeExpeditionRepository();
      final achEval = FakeAchievementEvaluator();

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );

      for (var i = 0; i < 3; i++) {
        await advanceTime.execute();
      }

      final pet = petRepo.getPets().single;
      expect(clockRepo.currentHour, 3);
      expect(pet.hunger, 50);
      expect(pet.happiness, 65);
      expect(pet.energy, 65);
      expect(pet.ageHours, 3);
      expect(pet.status, PetStatus.lapar);
      expect(pet.stage, PetStage.bayi);
    });

    test('TC-02: S0, Play -> Happiness 95, Energy 70, Hunger 25, CP 1, Coins 103',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository();
      final walletRepo = FakeWalletRepository();
      final achEval = FakeAchievementEvaluator();

      final playUseCase = PlayPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      final result = await playUseCase.execute(petRepo.getPets().single);
      final pet = petRepo.getPets().single;

      expect(result.isSuccess, isTrue);
      expect(pet.happiness, 95);
      expect(pet.energy, 70);
      expect(pet.hunger, 25);
      expect(pet.carePoints, 1);
      expect(walletRepo.balance, 103);
      expect(walletRepo.getTransactions().first.amount, 3);
      expect(walletRepo.getTransactions().first.description, 'Main');
      expect(clockRepo.currentHour, 0);
      expect(achEval.balanceChangedCalls, 1);
    });

    test('Play with Bola gives +25 Happiness and rejects when Energy < 15',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(id: 'p1', name: 'Mochi', happiness: 50, energy: 20),
        ],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository(
        initialItems: [
          InventoryItem(
            itemId: GameRules.itemIdBola,
            name: GameRules.itemNameBola,
            type: ShopItemType.toy,
            price: GameRules.priceBola,
            quantity: 1,
          ),
        ],
      );
      final walletRepo = FakeWalletRepository();
      final achEval = FakeAchievementEvaluator();

      final playUseCase = PlayPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      final first = await playUseCase.execute(petRepo.getPets().single);
      expect(first.isSuccess, isTrue);
      expect(petRepo.getPets().single.happiness, 75);
      expect(petRepo.getPets().single.energy, 10);

      final second = await playUseCase.execute(petRepo.getPets().single);
      expect(second.isSuccess, isFalse);
      expect(second.message, GameRules.msgTooTired);
    });

    test('TC-03: Feed Biskuit twice -> first succeeds, second Masih kenyang',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository();
      final achEval = FakeAchievementEvaluator();

      final feedUseCase = FeedPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      final first = await feedUseCase.execute(
        pet: petRepo.getPets().single,
        itemId: GameRules.itemIdBiskuit,
      );
      expect(first.isSuccess, isTrue);
      expect(petRepo.getPets().single.hunger, 5);
      expect(petRepo.getPets().single.carePoints, 1);
      expect(invRepo.getItem(GameRules.itemIdBiskuit)?.quantity, 1);
      expect(achEval.petFedCalls, 1);

      final second = await feedUseCase.execute(
        pet: petRepo.getPets().single,
        itemId: GameRules.itemIdBiskuit,
      );
      expect(second.isSuccess, isFalse);
      expect(second.message, GameRules.msgStillFull);
      expect(invRepo.getItem(GameRules.itemIdBiskuit)?.quantity, 1);
      expect(petRepo.getPets().single.carePoints, 1);
    });

    test('TC-04 & TC-05: Sakit rejections then heal with Obat', () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(id: 'p1', name: 'Mochi', hunger: 75, happiness: 50, energy: 50),
        ],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository(
        initialItems: [
          InventoryItem(
            itemId: GameRules.itemIdBiskuit,
            name: GameRules.itemNameBiskuit,
            type: ShopItemType.food,
            price: GameRules.priceBiskuit,
            quantity: 2,
          ),
          InventoryItem(
            itemId: GameRules.itemIdObat,
            name: GameRules.itemNameObat,
            type: ShopItemType.medicine,
            price: GameRules.priceObat,
            quantity: 1,
          ),
        ],
      );
      final expRepo = FakeExpeditionRepository();
      final walletRepo = FakeWalletRepository();
      final achEval = FakeAchievementEvaluator();

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );
      final playUseCase = PlayPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );
      final feedUseCase = FeedPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      // TC-04
      await advanceTime.execute();
      var pet = petRepo.getPets().single;
      expect(pet.hunger, 85);
      expect(pet.happiness, 45);
      expect(pet.energy, 45);
      expect(pet.status, PetStatus.sakit);

      final playRes = await playUseCase.execute(pet);
      expect(playRes.isSuccess, isFalse);
      expect(playRes.message, GameRules.msgSick);

      final foodRes = await feedUseCase.execute(
        pet: pet,
        itemId: GameRules.itemIdBiskuit,
      );
      expect(foodRes.isSuccess, isFalse);
      expect(foodRes.message, GameRules.msgSickNeedMedicine);

      // TC-05
      final medRes = await feedUseCase.execute(
        pet: pet,
        itemId: GameRules.itemIdObat,
      );
      pet = petRepo.getPets().single;
      expect(medRes.isSuccess, isTrue);
      expect(pet.hunger, 55);
      expect(pet.happiness, 75);
      expect(pet.status, PetStatus.lapar);
      expect(invRepo.getItem(GameRules.itemIdObat), isNull);
      expect(pet.carePoints, 1);
      expect(achEval.medicineHealCalls, 1);
    });

    test('TC-06: Pet runs away at 24th consecutive Sakit hour; free adoption works',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(id: 'p1', name: 'Mochi', hunger: 80, happiness: 10),
        ],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository();
      final expRepo = FakeExpeditionRepository();
      final walletRepo = FakeWalletRepository(initialAdjustment: -100); // 0 coins
      final achEval = FakeAchievementEvaluator();

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );
      final adoptUseCase = AdoptPetUseCase(
        petRepository: petRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      for (var i = 0; i < 23; i++) {
        final res = await advanceTime.execute();
        expect(res.runawayMessages, isEmpty);
        expect(petRepo.getPets(), hasLength(1));
      }

      final finalTick = await advanceTime.execute();
      expect(finalTick.runawayMessages, ['Mochi kabur karena tidak dirawat']);
      expect(petRepo.getPets(), isEmpty);
      expect(walletRepo.balance, 0);
      expect(invRepo.getItem(GameRules.itemIdBiskuit)?.quantity, 2);

      // FR-PET-08 free adoption
      final adoptRes = await adoptUseCase.adoptPet('Boba');
      expect(adoptRes.isSuccess, isTrue);
      expect(petRepo.getPets(), hasLength(1));
      expect(petRepo.getPets().single.name, 'Boba');
      expect(walletRepo.balance, 0);
    });

    test('TC-07: Multi-pet sleep advances 3 hours correctly', () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(id: 'p1', name: 'P1', hunger: 30, happiness: 70, energy: 50),
          const Pet(id: 'p2', name: 'P2', hunger: 20, happiness: 80, energy: 80),
        ],
      );
      final clockRepo = FakeGameClockRepository(initialHour: 5);
      final invRepo = FakeInventoryRepository();
      final expRepo = FakeExpeditionRepository();
      final achEval = FakeAchievementEvaluator();

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );
      final sleepUseCase = SleepPetUseCase(advanceTimeUseCase: advanceTime);

      final result = await sleepUseCase.execute(petRepo.getPets().first);
      expect(result.isSuccess, isTrue);
      expect(clockRepo.currentHour, 8);

      final p1 = petRepo.getPets()[0];
      final p2 = petRepo.getPets()[1];
      expect(p1.energy, 100);
      expect(p1.hunger, 45);
      expect(p1.happiness, 70);
      expect(p1.ageHours, 3);
      expect(p2.hunger, 50);
      expect(p2.happiness, 65);
      expect(p2.energy, 65);
      expect(p2.ageHours, 3);
    });

    test('TC-09: Stage progression Bayi -> Remaja -> Dewasa', () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(id: 'p1', name: 'Mochi', ageHours: 23, carePoints: 0),
          const Pet(
            id: 'p2',
            name: 'Oreo',
            ageHours: 72,
            carePoints: 29,
            hunger: 30,
          ),
        ],
      );
      final clockRepo = FakeGameClockRepository();
      final invRepo = FakeInventoryRepository();
      final expRepo = FakeExpeditionRepository();
      final achEval = FakeAchievementEvaluator();

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );
      final feedUseCase = FeedPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      await advanceTime.execute();
      expect(petRepo.getPets()[0].ageHours, 24);
      expect(petRepo.getPets()[0].stage, PetStage.remaja);
      expect(petRepo.getPets()[0].stage.playCoins, 5);

      await feedUseCase.execute(
        pet: petRepo.getPets()[1],
        itemId: GameRules.itemIdBiskuit,
      );
      expect(petRepo.getPets()[1].carePoints, 30);
      expect(petRepo.getPets()[1].stage, PetStage.dewasa);
      expect(petRepo.getPets()[1].stage.playCoins, 8);
    });

    test('TC-10: Adopt preconditions, 150 coin deduction, max 3 pets',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Baby', ageHours: 5)],
      );
      final clockRepo = FakeGameClockRepository();
      final walletRepo = FakeWalletRepository(initialAdjustment: 400); // 500
      final achEval = FakeAchievementEvaluator();

      final adoptUseCase = AdoptPetUseCase(
        petRepository: petRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      // (a) Only Baby pet
      final resA = await adoptUseCase.adoptPet('Second');
      expect(resA.isSuccess, isFalse);
      expect(resA.message, GameRules.msgNeedTeenPet);

      // (b) Upgrade to Teen and adopt 2nd pet
      await petRepo.updatePet(
        const Pet(id: 'p1', name: 'Teen', ageHours: 24),
      );
      final resB = await adoptUseCase.adoptPet('Second');
      expect(resB.isSuccess, isTrue);
      expect(walletRepo.balance, 350);
      expect(petRepo.getPets(), hasLength(2));

      // (c) Adopt 3rd pet, then 4th rejected
      final resC1 = await adoptUseCase.adoptPet('Third');
      expect(resC1.isSuccess, isTrue);
      expect(achEval.lastAdoptedTotalPets, 3);
      expect(walletRepo.balance, 200);

      final resC2 = await adoptUseCase.adoptPet('Fourth');
      expect(resC2.isSuccess, isFalse);
      expect(resC2.message, GameRules.msgMaxPets);
    });

    test('TC-16: Vitamin once per day per pet', () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Mochi', energy: 30)],
      );
      final clockRepo = FakeGameClockRepository(initialHour: 10);
      final invRepo = FakeInventoryRepository(
        initialItems: [
          InventoryItem(
            itemId: GameRules.itemIdVitamin,
            name: GameRules.itemNameVitamin,
            type: ShopItemType.supplement,
            price: GameRules.priceVitamin,
            quantity: 2,
          ),
        ],
      );
      final achEval = FakeAchievementEvaluator();

      final feedUseCase = FeedPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );

      final first = await feedUseCase.execute(
        pet: petRepo.getPets().single,
        itemId: GameRules.itemIdVitamin,
      );
      expect(first.isSuccess, isTrue);
      expect(petRepo.getPets().single.energy, 70);
      expect(petRepo.getPets().single.carePoints, 1);

      final second = await feedUseCase.execute(
        pet: petRepo.getPets().single,
        itemId: GameRules.itemIdVitamin,
      );
      expect(second.isSuccess, isFalse);
      expect(second.message, GameRules.msgVitaminAlreadyTaken);
      expect(invRepo.getItem(GameRules.itemIdVitamin)?.quantity, 1);

      // Next day (Hour 24 = Day 2) allows Vitamin again
      await clockRepo.setHour(24);
      final third = await feedUseCase.execute(
        pet: petRepo.getPets().single,
        itemId: GameRules.itemIdVitamin,
      );
      expect(third.isSuccess, isTrue);
    });

    test('TC-17: Pet on expedition rejects Play, advances Hunger +5/h, returns at endHour',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [
          const Pet(
            id: 'p1',
            name: 'Mochi',
            ageHours: 25,
            hunger: 30,
            energy: 20,
            expeditionEndHour: 34,
          ),
        ],
      );
      final clockRepo = FakeGameClockRepository(initialHour: 30);
      final invRepo = FakeInventoryRepository();
      final walletRepo = FakeWalletRepository();
      final expRepo = FakeExpeditionRepository(
        active: [
          const Expedition(
            id: 'e1',
            petId: 'p1',
            petName: 'Mochi',
            destinationId: 'taman',
            destinationName: 'Taman Kota',
            startHour: 30,
            endHour: 34,
          ),
        ],
      );
      final achEval = FakeAchievementEvaluator();

      final playUseCase = PlayPetUseCase(
        petRepository: petRepo,
        inventoryRepository: invRepo,
        walletRepository: walletRepo,
        gameClockRepository: clockRepo,
        achievementEvaluator: achEval,
      );
      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );

      final playRejected = await playUseCase.execute(petRepo.getPets().single);
      expect(playRejected.isSuccess, isFalse);
      expect(playRejected.message, GameRules.msgOnExpedition);

      for (var i = 0; i < 4; i++) {
        await advanceTime.execute();
      }

      final pet = petRepo.getPets().single;
      expect(clockRepo.currentHour, 34);
      expect(pet.hunger, 50);
      expect(pet.energy, 20);
      expect(pet.isOnExpedition, isFalse);
      expect(expRepo.getActiveExpeditions(), isEmpty);
      expect(expRepo.getPendingRewards(), hasLength(1));
    });

    test('TW-05: Initial Biskuit expire at Hour 48; later Biskuit expire 48h after entry',
        () async {
      final petRepo = FakePetRepository(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
      );
      final clockRepo = FakeGameClockRepository(initialHour: 46);
      final invRepo = FakeInventoryRepository();
      final expRepo = FakeExpeditionRepository();
      final achEval = FakeAchievementEvaluator();

      // Add 1 fresh Biskuit at Hour 10 (expires at Hour 58)
      await invRepo.addItem(
        ShopItem.knownById(GameRules.itemIdBiskuit)!,
        1,
        10,
      );

      final advanceTime = AdvanceTimeUseCase(
        petRepository: petRepo,
        gameClockRepository: clockRepo,
        inventoryRepository: invRepo,
        expeditionRepository: expRepo,
        achievementEvaluator: achEval,
      );

      await advanceTime.execute(); // Hour 47
      expect(invRepo.getItem(GameRules.itemIdBiskuit)?.quantity, 3);

      await advanceTime.execute(); // Hour 48 -> 2 initial expire, 1 remains
      expect(invRepo.getItem(GameRules.itemIdBiskuit)?.quantity, 1);

      await clockRepo.setHour(57);
      await advanceTime.execute(); // Hour 58 -> fresh Biskuit expires too
      expect(invRepo.getItem(GameRules.itemIdBiskuit), isNull);
    });

    test('TW-09: Claimable allowance with consecutive streak bonus up to +25 and reset on miss',
        () async {
      final clockRepo = FakeGameClockRepository(initialHour: 23);
      final walletRepo = FakeWalletRepository();
      final achEval = FakeAchievementEvaluator();

      final claimUseCase = ClaimAllowanceUseCase(
        gameClockRepository: clockRepo,
        walletRepository: walletRepo,
        achievementEvaluator: achEval,
      );

      // Day 1 (Hour 23) -> not available yet
      final day1Res = await claimUseCase.execute();
      expect(day1Res.isSuccess, isFalse);

      // Day 2 (Hour 24) -> +20
      await clockRepo.setHour(24);
      final day2Res = await claimUseCase.execute();
      expect(day2Res.isSuccess, isTrue);
      expect(walletRepo.balance, 120);
      expect(walletRepo.getTransactions().first.description, 'Uang saku');

      // Same day second claim -> rejected
      final day2Dup = await claimUseCase.execute();
      expect(day2Dup.isSuccess, isFalse);

      // Consecutive Day 3..8: +25, +30, +35, +40, +45, +45 (cap at +25 bonus)
      final expectedTotals = [145, 175, 210, 250, 295, 340];
      for (var i = 0; i < expectedTotals.length; i++) {
        await clockRepo.setHour(48 + i * 24);
        final res = await claimUseCase.execute();
        expect(res.isSuccess, isTrue);
        expect(walletRepo.balance, expectedTotals[i]);
      }

      // Skip a day (from Day 8 -> Day 10): streak resets to +20
      await clockRepo.setHour(9 * 24);
      final afterMiss = await claimUseCase.execute();
      expect(afterMiss.isSuccess, isTrue);
      expect(walletRepo.balance, 360);
    });

    test('NFR-DAT-01: PetRepositoryImpl & GameClockRepositoryImpl persist across restart',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage1 = StorageService();
      await storage1.init();

      final petRepo1 = PetRepositoryImpl(storage1);
      final clockRepo1 = GameClockRepositoryImpl(storage1);
      await petRepo1.init();
      await clockRepo1.init();

      await petRepo1.addPet(
        const Pet(
          id: 'p1',
          name: 'Mochi',
          hunger: 40,
          happiness: 75,
          energy: 60,
          ageHours: 30,
          carePoints: 12,
          consecutiveSickHours: 3,
          lastVitaminDay: 2,
        ),
      );
      await clockRepo1.setHour(30);
      await clockRepo1.recordAllowanceClaimed(2, 1);

      // Simulate restart with fresh StorageService + Repositories
      final storage2 = StorageService();
      await storage2.init();
      final petRepo2 = PetRepositoryImpl(storage2);
      final clockRepo2 = GameClockRepositoryImpl(storage2);
      await petRepo2.init();
      await clockRepo2.init();

      expect(petRepo2.hasStartedGame, isTrue);
      expect(petRepo2.getPets().single.name, 'Mochi');
      expect(petRepo2.getPets().single.ageHours, 30);
      expect(petRepo2.getPets().single.consecutiveSickHours, 3);
      expect(petRepo2.getPets().single.lastVitaminDay, 2);
      expect(clockRepo2.currentHour, 30);
      expect(clockRepo2.state.lastAllowanceClaimedDay, 2);
      expect(clockRepo2.state.allowanceStreak, 1);
    });
  });
}
