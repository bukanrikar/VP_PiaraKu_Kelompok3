import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/expedition_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/wallet_repository.dart';

class AchievementTracker implements AchievementEvaluator {
  AchievementTracker({
    required this._achievementRepository,
    required this._expeditionRepository,
    required this._gameClockRepository,
    required this._walletRepository,
  });

  final AchievementRepository _achievementRepository;
  final ExpeditionRepository _expeditionRepository;
  final GameClockRepository _gameClockRepository;
  final WalletRepository _walletRepository;

  @override
  Future<void> onPetFed({
    required Pet updatedPet,
    required bool gaveMedicineToSickPet,
  }) async {
    await _unlockAndReward(GameRules.achievementIdSahabatPertama);
    if (gaveMedicineToSickPet && updatedPet.status != PetStatus.sakit) {
      await _unlockAndReward(GameRules.achievementIdDokterHewan);
    }
    if (updatedPet.stage == PetStage.dewasa) {
      await _unlockAndReward(GameRules.achievementIdTumbuhDewasa);
    }
  }

  @override
  Future<void> onPetAdopted({required int totalPets}) async {
    if (totalPets >= GameRules.keluargaBesarRequiredPets) {
      await _unlockAndReward(GameRules.achievementIdKeluargaBesar);
    }
  }

  @override
  Future<void> onClockAdvanced({required List<Pet> pets}) async {
    if (pets.any((pet) => pet.stage == PetStage.dewasa)) {
      await _unlockAndReward(GameRules.achievementIdTumbuhDewasa);
    }
  }

  @override
  Future<void> onBalanceChanged() async {
    if (_walletRepository.balance >= GameRules.juraganMinBalance) {
      await _unlockAndReward(GameRules.achievementIdJuragan);
    }
  }

  @override
  Future<void> onExpeditionRewardClaimed() async {
    if (_expeditionRepository.claimedRewardsCount >=
        GameRules.penjelajahRequiredClaims) {
      await _unlockAndReward(GameRules.achievementIdPenjelajah);
    }
  }

  Future<void> _unlockAndReward(String achievementId) async {
    final hour = _gameClockRepository.currentHour;
    final achievement = await _achievementRepository.unlockAchievement(
      achievementId,
      hour,
    );
    if (achievement == null) return;

    await _walletRepository.addTransaction(
      hour: hour,
      amount: achievement.rewardCoins,
      description: GameRules.txAchievement(achievement.name),
    );
    await onBalanceChanged();
  }
}
