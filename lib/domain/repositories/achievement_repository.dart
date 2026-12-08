import 'dart:async';

import '../models/achievement.dart';
import '../models/pet.dart';

/// Inter-module contract owning achievements (NFR-ARS-06, NFR-ARS-07).
/// Implemented by Member 3 (`AchievementRepositoryImpl`).
abstract class AchievementRepository {
  Future<void> init();

  Stream<List<Achievement>> watchAchievements();
  List<Achievement> getAchievements();

  /// Emits each time an achievement transitions from locked to unlocked (UI-07).
  Stream<Achievement> watchNewlyUnlocked();

  /// Unlocks [achievementId] at [hour] if still locked (FR-PCP-01).
  /// Returns the unlocked [Achievement], or null if already unlocked.
  Future<Achievement?> unlockAchievement(String achievementId, int hour);
}

/// Abstract port allowing Module A and Module B use cases to trigger immediate
/// achievement evaluation (FR-PCP-02) without depending on Module C's concrete class.
/// Implemented by Member 3 (`AchievementTracker`).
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
