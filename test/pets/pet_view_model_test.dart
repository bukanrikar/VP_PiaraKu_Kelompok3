import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/pet.dart';
import 'package:piaraku/domain/use_cases/pets/adopt_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/advance_time_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/claim_allowance_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/feed_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/play_pet_use_case.dart';
import 'package:piaraku/domain/use_cases/pets/sleep_pet_use_case.dart';
import 'package:piaraku/ui/pets/viewmodels/pet_view_model.dart';
import 'package:piaraku/ui/pets/views/first_name_screen.dart';
import 'package:piaraku/ui/pets/views/pet_screen.dart';
import 'fake_repositories.dart';

({
  PetViewModel vm,
  FakePetRepository petRepo,
  FakeGameClockRepository clockRepo,
  FakeWalletRepository walletRepo,
  FakeInventoryRepository invRepo,
}) _buildTestViewModel({
  List<Pet>? initialPets,
  bool hasStarted = true,
  int initialHour = 0,
}) {
  final petRepo = FakePetRepository(
    initialPets: initialPets,
    hasStarted: hasStarted,
  );
  final clockRepo = FakeGameClockRepository(initialHour: initialHour);
  final invRepo = FakeInventoryRepository();
  final walletRepo = FakeWalletRepository();
  final expRepo = FakeExpeditionRepository();
  final achEval = FakeAchievementEvaluator();

  final advanceTime = AdvanceTimeUseCase(
    petRepository: petRepo,
    gameClockRepository: clockRepo,
    inventoryRepository: invRepo,
    expeditionRepository: expRepo,
    achievementEvaluator: achEval,
  );

  final vm = PetViewModel(
    petRepository: petRepo,
    gameClockRepository: clockRepo,
    inventoryRepository: invRepo,
    feedPetUseCase: FeedPetUseCase(
      petRepository: petRepo,
      inventoryRepository: invRepo,
      gameClockRepository: clockRepo,
      achievementEvaluator: achEval,
    ),
    playPetUseCase: PlayPetUseCase(
      petRepository: petRepo,
      inventoryRepository: invRepo,
      walletRepository: walletRepo,
      gameClockRepository: clockRepo,
      achievementEvaluator: achEval,
    ),
    sleepPetUseCase: SleepPetUseCase(advanceTimeUseCase: advanceTime),
    advanceTimeUseCase: advanceTime,
    adoptPetUseCase: AdoptPetUseCase(
      petRepository: petRepo,
      walletRepository: walletRepo,
      gameClockRepository: clockRepo,
      achievementEvaluator: achEval,
    ),
    claimAllowanceUseCase: ClaimAllowanceUseCase(
      gameClockRepository: clockRepo,
      walletRepository: walletRepo,
      achievementEvaluator: achEval,
    ),
  );

  return (
    vm: vm,
    petRepo: petRepo,
    clockRepo: clockRepo,
    walletRepo: walletRepo,
    invRepo: invRepo,
  );
}

void main() {
  group('PetViewModel & Module A Views', () {
    test('createFirstPet validates name length and creates initial pet',
        () async {
      final ctx = _buildTestViewModel(hasStarted: false);
      addTearDown(ctx.vm.dispose);

      final emptyResult = await ctx.vm.createFirstPet('   ');
      expect(emptyResult, isFalse);
      expect(ctx.vm.state.snackBarMessage, GameRules.msgInvalidPetName);

      ctx.vm.clearSnackBar();
      final validResult = await ctx.vm.createFirstPet('Mochi');
      expect(validResult, isTrue);
      expect(ctx.vm.state.pets.single.name, 'Mochi');
      expect(ctx.vm.state.selectedPet?.name, 'Mochi');
    });

    test('PetViewModel exposes allowance claim at Hour 24 and updates coins',
        () async {
      final ctx = _buildTestViewModel(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
        initialHour: 23,
      );
      addTearDown(ctx.vm.dispose);

      expect(ctx.vm.state.canClaimAllowance, isFalse);

      await ctx.vm.skipOneHour();
      expect(ctx.vm.state.currentHour, 24);
      expect(ctx.vm.state.canClaimAllowance, isTrue);
      expect(ctx.vm.state.nextAllowanceAmount, 20);

      await ctx.vm.claimAllowance();
      expect(ctx.vm.state.canClaimAllowance, isFalse);
      expect(ctx.walletRepo.balance, 120);
    });

    test('validateCanOpenAdoptDialog surfaces SnackBar error when only Baby pet',
        () {
      final ctx = _buildTestViewModel(
        initialPets: [const Pet(id: 'p1', name: 'Mochi', ageHours: 5)],
      );
      addTearDown(ctx.vm.dispose);

      final allowed = ctx.vm.validateCanOpenAdoptDialog();
      expect(allowed, isFalse);
      expect(ctx.vm.state.snackBarMessage, GameRules.msgNeedTeenPet);
    });

    testWidgets('FirstNameScreen creates pet and clears input', (tester) async {
      final ctx = _buildTestViewModel(hasStarted: false);
      addTearDown(ctx.vm.dispose);

      await tester.pumpWidget(
        MaterialApp(home: FirstNameScreen(viewModel: ctx.vm)),
      );

      await tester.enterText(find.byType(TextField), 'Kiko');
      await tester.tap(find.text('Mulai Merawat'));
      await tester.pumpAndSettle();

      expect(ctx.petRepo.getPets().single.name, 'Kiko');
    });

    testWidgets('PetScreen displays pet info and Skip 1 hour updates UI',
        (tester) async {
      final ctx = _buildTestViewModel(
        initialPets: [const Pet(id: 'p1', name: 'Mochi')],
      );
      addTearDown(ctx.vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PetScreen(viewModel: ctx.vm)),
        ),
      );

      expect(find.text('Mochi'), findsOneWidget);
      expect(find.text('Sehat'), findsOneWidget);

      await tester.tap(find.text('Lewati 1 Jam'));
      await tester.pumpAndSettle();

      expect(ctx.clockRepo.currentHour, 1);
      expect(find.text('Bayi · Umur 1 jam · CP 0'), findsOneWidget);
    });
  });
}
