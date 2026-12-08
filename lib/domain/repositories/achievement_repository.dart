import 'dart:async';
import '../models/achievement.dart';
import '../models/pet.dart';
abstract class AchievementRepository {
  Future<void> init();

  Stream<List<Achievement>> watchAchievements();
  List<Achievement> getAchievements();

  Stream<Achievement> watchNewlyUnlocked();

  Future<Achievement?> unlockAchievement(String achievementId, int hour);
}
abstract class AchievementEvaluator {
  Future<void> onPetFed({
    required Pet updatedPet,
    required bool gaveMedicineToSickPet,
  });

  Future<void> onPetAdopted({required int totalPets});
  Future<void> onClockAdvanced({required List<Pet> pets});
  Future<void> onBalanceChanged();
  Future<void> onExpeditionRewardClaimed();
}
