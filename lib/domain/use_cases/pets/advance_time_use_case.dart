import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/expedition_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/pet_repository.dart';
import 'pet_action_result.dart';

/// Advances simulated game clock hour-by-hour (FR-WKT-01, FR-WKT-02, FR-WKT-03,
/// FR-PET-09, FR-EKS-04, FR-PCP-02, TW-05, TW-09).
class AdvanceTimeUseCase {
  AdvanceTimeUseCase({
    required this._petRepository,
    required this._gameClockRepository,
    required this._inventoryRepository,
    required this._expeditionRepository,
    required this._achievementEvaluator,
  });

  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final InventoryRepository _inventoryRepository;
  final ExpeditionRepository _expeditionRepository;
  final AchievementEvaluator _achievementEvaluator;

  Future<PetActionResult> execute({
    int hours = 1,
    String? sleepingPetId,
  }) async {
    final runawayMessages = <String>[];

    for (var step = 0; step < hours; step++) {
      final newHour = _gameClockRepository.currentHour + 1;
      await _gameClockRepository.setHour(newHour);

      final currentPets = _petRepository.getPets();
      final updatedPets = <Pet>[];

      // (1) Update every pet's stats per FR-WKT-03 & (2) sick-hour counter (FR-PET-09)
      for (final pet in currentPets) {
        final Pet statUpdated;
        if (pet.isOnExpedition) {
          statUpdated = pet.copyWith(
            hunger: pet.hunger + GameRules.hourlyExpeditionHungerDelta,
            ageHours: pet.ageHours + GameRules.hourlyAgeDelta,
          );
        } else if (pet.id == sleepingPetId) {
          statUpdated = pet.copyWith(
            energy: pet.energy + GameRules.hourlySleepingEnergyDelta,
            hunger: pet.hunger + GameRules.hourlySleepingHungerDelta,
            happiness:
                pet.happiness + GameRules.hourlySleepingHappinessDelta,
            ageHours: pet.ageHours + GameRules.hourlyAgeDelta,
          );
        } else {
          statUpdated = pet.copyWith(
            hunger: pet.hunger + GameRules.hourlyAtHomeHungerDelta,
            happiness: pet.happiness + GameRules.hourlyAtHomeHappinessDelta,
            energy: pet.energy + GameRules.hourlyAtHomeEnergyDelta,
            ageHours: pet.ageHours + GameRules.hourlyAgeDelta,
          );
        }

        // FR-PET-09: Pets on an expedition are not counted.
        final int nextSickHours;
        if (statUpdated.isOnExpedition) {
          nextSickHours = statUpdated.consecutiveSickHours;
        } else if (statUpdated.status == PetStatus.sakit) {
          nextSickHours = statUpdated.consecutiveSickHours + 1;
        } else {
          nextSickHours = 0;
        }

        final withSickCounter = statUpdated.copyWith(
          consecutiveSickHours: nextSickHours,
        );

        // (3) Process pets that run away
        if (withSickCounter.consecutiveSickHours >=
            GameRules.sickRunawayThresholdHours) {
          runawayMessages.add(GameRules.msgPetRanAway(withSickCounter.name));
        } else {
          updatedPets.add(withSickCounter);
        }
      }

      // (4) TW-09: Allowance is manually claimed by player (not auto-added here).
      // TW-05: Expire Biskuit units that reached 48 hours in inventory.
      await _inventoryRepository.removeExpiredItems(newHour);

      // (5) Mark finished expeditions (FR-EKS-04) & return pets home
      final completed =
          await _expeditionRepository.completeFinishedExpeditions(newHour);
      final completedPetIds = completed.map((e) => e.petId).toSet();

      final finalPets = [
        for (final pet in updatedPets)
          if (completedPetIds.contains(pet.id) ||
              (pet.expeditionEndHour != null &&
                  pet.expeditionEndHour! <= newHour))
            pet.copyWith(clearExpeditionEndHour: true)
          else
            pet,
      ];

      await _petRepository.savePets(finalPets);

      // (6) Evaluate achievements (FR-PCP-02: Tumbuh Dewasa)
      await _achievementEvaluator.onClockAdvanced(pets: finalPets);
    }

    return PetActionResult.success(runawayMessages: runawayMessages);
  }
}
