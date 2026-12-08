import 'package:flutter_test/flutter_test.dart';
import 'package:piaraku/domain/constants/game_rules.dart';
import 'package:piaraku/domain/models/achievement.dart';
import 'package:piaraku/domain/models/expedition.dart';
import 'package:piaraku/domain/models/pending_reward.dart';
import 'package:piaraku/domain/models/pet.dart';
import 'package:piaraku/domain/models/wallet_transaction.dart';
import 'package:piaraku/domain/repositories/achievement_repository.dart';
import 'package:piaraku/domain/repositories/expedition_repository.dart';
import 'package:piaraku/domain/repositories/game_clock_repository.dart';
import 'package:piaraku/domain/repositories/wallet_repository.dart';
import 'package:piaraku/domain/use_cases/expeditions/achievement_tracker.dart';

void main() {
  late _FakeAchievementRepository achievements;
  late _FakeExpeditionRepository expeditions;
  late _FakeGameClockRepository clock;
  late _FakeWalletRepository wallet;
  late AchievementTracker tracker;

  setUp(() {
    achievements = _FakeAchievementRepository();
    expeditions = _FakeExpeditionRepository();
    clock = _FakeGameClockRepository(currentHour: 42);
    wallet = _FakeWalletRepository();
    tracker = AchievementTracker(
      achievementRepository: achievements,
      expeditionRepository: expeditions,
      gameClockRepository: clock,
      walletRepository: wallet,
    );
  });

  test('unlocks feed and healed-pet achievements with their rewards', () async {
    const healthyPet = Pet(
      id: 'pet-1',
      name: 'Milo',
      hunger: 20,
      happiness: 80,
      energy: 80,
    );

    await tracker.onPetFed(updatedPet: healthyPet, gaveMedicineToSickPet: true);

    expect(
      achievements.unlockedIds,
      containsAll([
        GameRules.achievementIdSahabatPertama,
        GameRules.achievementIdDokterHewan,
      ]),
    );
    expect(wallet.transactions, hasLength(2));
    expect(
      wallet.transactions.map((transaction) => transaction.description),
      containsAll([
        GameRules.txAchievement(GameRules.achievementNameSahabatPertama),
        GameRules.txAchievement(GameRules.achievementNameDokterHewan),
      ]),
    );
    expect(
      wallet.transactions.every((transaction) => transaction.hour == 42),
      isTrue,
    );
  });

  test('requires medicine to heal a sick pet for Dokter Hewan', () async {
    const stillSickPet = Pet(
      id: 'pet-1',
      name: 'Milo',
      hunger: GameRules.sickHungerThreshold,
    );

    await tracker.onPetFed(
      updatedPet: stillSickPet,
      gaveMedicineToSickPet: true,
    );

    expect(
      achievements.unlockedIds,
      isNot(contains(GameRules.achievementIdDokterHewan)),
    );
  });

  test('evaluates adult growth when feeding increases care points', () async {
    const adultPet = Pet(
      id: 'pet-1',
      name: 'Milo',
      ageHours: GameRules.adultMinAgeHours,
      carePoints: GameRules.adultMinCarePoints,
    );

    await tracker.onPetFed(
      updatedPet: adultPet,
      gaveMedicineToSickPet: false,
    );

    expect(
      achievements.unlockedIds,
      contains(GameRules.achievementIdTumbuhDewasa),
    );
  });

  test(
    'unlocks family and adult achievements only when requirements are met',
    () async {
      await tracker.onPetAdopted(totalPets: 2);
      await tracker.onClockAdvanced(pets: const []);
      expect(achievements.unlockedIds, isEmpty);

      await tracker.onPetAdopted(totalPets: 3);
      await tracker.onClockAdvanced(
        pets: const [
          Pet(
            id: 'adult',
            name: 'Milo',
            ageHours: GameRules.adultMinAgeHours,
            carePoints: GameRules.adultMinCarePoints,
          ),
        ],
      );

      expect(
        achievements.unlockedIds,
        containsAll([
          GameRules.achievementIdKeluargaBesar,
          GameRules.achievementIdTumbuhDewasa,
        ]),
      );
    },
  );

  test('unlocks Juragan when balance reaches the required threshold', () async {
    wallet.balance = GameRules.juraganMinBalance;

    await tracker.onBalanceChanged();

    expect(achievements.unlockedIds, contains(GameRules.achievementIdJuragan));
    expect(
      wallet.transactions.single.amount,
      GameRules.achievementRewardJuragan,
    );
    expect(
      wallet.balance,
      GameRules.juraganMinBalance + GameRules.achievementRewardJuragan,
    );
  });

  test('unlocks Penjelajah after three claimed expedition rewards', () async {
    expeditions.claimedRewardsCount = GameRules.penjelajahRequiredClaims - 1;
    await tracker.onExpeditionRewardClaimed();
    expect(
      achievements.unlockedIds,
      isNot(contains(GameRules.achievementIdPenjelajah)),
    );

    expeditions.claimedRewardsCount = GameRules.penjelajahRequiredClaims;
    await tracker.onExpeditionRewardClaimed();

    expect(
      achievements.unlockedIds,
      contains(GameRules.achievementIdPenjelajah),
    );
  });

  test('does not award the same achievement twice', () async {
    await tracker.onPetAdopted(totalPets: 3);
    await tracker.onPetAdopted(totalPets: 3);

    expect(
      achievements.unlockedIds.where(
        (id) => id == GameRules.achievementIdKeluargaBesar,
      ),
      hasLength(1),
    );
    expect(
      wallet.transactions.where(
        (transaction) =>
            transaction.description ==
            GameRules.txAchievement(GameRules.achievementNameKeluargaBesar),
      ),
      hasLength(1),
    );
  });
}

class _FakeAchievementRepository implements AchievementRepository {
  _FakeAchievementRepository()
    : _achievements = List.of(_initialAchievements());

  final List<Achievement> _achievements;
  final List<String> unlockedIds = [];

  @override
  Future<void> init() async {}

  @override
  List<Achievement> getAchievements() => List.unmodifiable(_achievements);

  @override
  Stream<List<Achievement>> watchAchievements() =>
      const Stream<List<Achievement>>.empty();

  @override
  Stream<Achievement> watchNewlyUnlocked() => const Stream<Achievement>.empty();

  @override
  Future<Achievement?> unlockAchievement(String achievementId, int hour) async {
    final index = _achievements.indexWhere(
      (achievement) => achievement.id == achievementId,
    );
    if (index == -1) {
      throw ArgumentError.value(achievementId, 'achievementId');
    }
    final current = _achievements[index];
    if (current.isUnlocked) return null;

    final unlocked = current.copyWith(isUnlocked: true, unlockedAtHour: hour);
    _achievements[index] = unlocked;
    unlockedIds.add(achievementId);
    return unlocked;
  }
}

List<Achievement> _initialAchievements() => const [
  Achievement(
    id: GameRules.achievementIdSahabatPertama,
    name: GameRules.achievementNameSahabatPertama,
    description: GameRules.achievementDescSahabatPertama,
    rewardCoins: GameRules.achievementRewardSahabatPertama,
  ),
  Achievement(
    id: GameRules.achievementIdDokterHewan,
    name: GameRules.achievementNameDokterHewan,
    description: GameRules.achievementDescDokterHewan,
    rewardCoins: GameRules.achievementRewardDokterHewan,
  ),
  Achievement(
    id: GameRules.achievementIdPenjelajah,
    name: GameRules.achievementNamePenjelajah,
    description: GameRules.achievementDescPenjelajah,
    rewardCoins: GameRules.achievementRewardPenjelajah,
  ),
  Achievement(
    id: GameRules.achievementIdKeluargaBesar,
    name: GameRules.achievementNameKeluargaBesar,
    description: GameRules.achievementDescKeluargaBesar,
    rewardCoins: GameRules.achievementRewardKeluargaBesar,
  ),
  Achievement(
    id: GameRules.achievementIdTumbuhDewasa,
    name: GameRules.achievementNameTumbuhDewasa,
    description: GameRules.achievementDescTumbuhDewasa,
    rewardCoins: GameRules.achievementRewardTumbuhDewasa,
  ),
  Achievement(
    id: GameRules.achievementIdJuragan,
    name: GameRules.achievementNameJuragan,
    description: GameRules.achievementDescJuragan,
    rewardCoins: GameRules.achievementRewardJuragan,
  ),
];

class _FakeExpeditionRepository implements ExpeditionRepository {
  @override
  int claimedRewardsCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => const [];

  @override
  List<Expedition> getActiveExpeditions() => const [];

  @override
  Stream<List<Expedition>> watchActiveExpeditions() =>
      const Stream<List<Expedition>>.empty();

  @override
  List<PendingReward> getPendingRewards() => const [];

  @override
  Stream<List<PendingReward>> watchPendingRewards() =>
      const Stream<List<PendingReward>>.empty();

  @override
  Future<void> addExpedition(Expedition expedition) async {}

  @override
  Future<List<Expedition>> completeFinishedExpeditions(int currentHour) async =>
      const [];

  @override
  Future<Map<String, dynamic>> claimReward(String pendingRewardId) async =>
      const {};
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

class _FakeWalletRepository implements WalletRepository {
  _FakeWalletRepository() : balance = GameRules.initialCoins;

  @override
  int balance;
  final List<WalletTransaction> transactions = [];

  @override
  Future<void> init() async {}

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
    balance += amount;
  }
}
