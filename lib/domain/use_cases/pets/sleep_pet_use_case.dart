import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import 'advance_time_use_case.dart';
import 'pet_action_result.dart';

/// Puts the selected pet to sleep for 3 hours (FR-PET-02, FR-PET-04).
class SleepPetUseCase {
  SleepPetUseCase({required this._advanceTimeUseCase});

  final AdvanceTimeUseCase _advanceTimeUseCase;

  Future<PetActionResult> execute(Pet pet) async {
    if (pet.isOnExpedition) {
      return const PetActionResult.rejected(GameRules.msgOnExpedition);
    }
    if (pet.energy >= GameRules.sleepMaxEnergy) {
      return const PetActionResult.rejected(GameRules.msgNotSleepy);
    }

    return _advanceTimeUseCase.execute(
      hours: GameRules.sleepDurationHours,
      sleepingPetId: pet.id,
    );
  }
}
