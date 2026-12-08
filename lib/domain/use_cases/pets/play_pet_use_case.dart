import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/inventory_repository.dart';
import '../../repositories/pet_repository.dart';
import '../../repositories/wallet_repository.dart';
import 'pet_action_result.dart';

/// Plays with the selected pet (FR-PET-02, FR-PET-03, FR-PCP-02).
class PlayPetUseCase {
  PlayPetUseCase({
    required this._petRepository,
    required this._inventoryRepository,
    required this._walletRepository,
    required this._gameClockRepository,
    required this._achievementEvaluator,
  });

  final PetRepository _petRepository;
  final InventoryRepository _inventoryRepository;
  final WalletRepository _walletRepository;
  final GameClockRepository _gameClockRepository;
  final AchievementEvaluator _achievementEvaluator;

  Future<PetActionResult> execute(Pet pet) async {
    if (pet.isOnExpedition) {
      return const PetActionResult.rejected(GameRules.msgOnExpedition);
    }
    if (pet.status == PetStatus.sakit) {
      return const PetActionResult.rejected(GameRules.msgSick);
    }
    if (pet.energy < GameRules.playMinEnergy) {
      return const PetActionResult.rejected(GameRules.msgTooTired);
    }

    final hasBola = _inventoryRepository.hasItem(GameRules.itemIdBola);
    final happinessGain = hasBola
        ? GameRules.playHappinessGainWithBola
        : GameRules.playHappinessGain;
    final coinsEarned = pet.stage.playCoins;

    final updatedPet = pet.copyWith(
      happiness: pet.happiness + happinessGain,
      energy: pet.energy - GameRules.playEnergyCost,
      hunger: pet.hunger + GameRules.playHungerGain,
      carePoints: pet.carePoints + GameRules.playCarePointsGain,
    );

    await _petRepository.updatePet(updatedPet);
    await _walletRepository.addTransaction(
      hour: _gameClockRepository.currentHour,
      amount: coinsEarned,
      description: GameRules.txPlay(),
    );

    await _achievementEvaluator.onBalanceChanged();
    await _achievementEvaluator.onClockAdvanced(pets: _petRepository.getPets());

    return PetActionResult.success(
      message: 'Bermain bersama ${pet.name}! +$coinsEarned koin',
    );
  }
}
