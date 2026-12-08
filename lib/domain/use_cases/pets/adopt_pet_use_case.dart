import '../../constants/game_rules.dart';
import '../../models/pet.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/pet_repository.dart';
import '../../repositories/wallet_repository.dart';
import 'pet_action_result.dart';

/// Handles initial pet naming (UI-01), normal adoption (FR-PET-07),
/// and free emergency adoption when 0 pets remain (FR-PET-08).
class AdoptPetUseCase {
  AdoptPetUseCase({
    required this._petRepository,
    required this._walletRepository,
    required this._gameClockRepository,
    required this._achievementEvaluator,
  });

  final PetRepository _petRepository;
  final WalletRepository _walletRepository;
  final GameClockRepository _gameClockRepository;
  final AchievementEvaluator _achievementEvaluator;

  /// Checks whether the player can open the adoption flow (FR-PET-07, FR-PET-08).
  PetActionResult validateEligibility() {
    final pets = _petRepository.getPets();
    if (pets.isEmpty) {
      return const PetActionResult.success();
    }
    if (pets.length >= GameRules.maxPets) {
      return const PetActionResult.rejected(GameRules.msgMaxPets);
    }
    final hasTeenOrAdult = pets.any(
      (p) => p.stage == PetStage.remaja || p.stage == PetStage.dewasa,
    );
    if (!hasTeenOrAdult) {
      return const PetActionResult.rejected(GameRules.msgNeedTeenPet);
    }
    if (_walletRepository.balance < GameRules.adoptCost) {
      return const PetActionResult.rejected(GameRules.msgInsufficientCoins);
    }
    return const PetActionResult.success();
  }

  /// Creates the first pet on UI-01 (free, no preconditions).
  Future<PetActionResult> createFirstPet(String rawName) async {
    final name = rawName.trim();
    if (name.length < GameRules.minPetNameLength ||
        name.length > GameRules.maxPetNameLength) {
      return const PetActionResult.rejected(GameRules.msgInvalidPetName);
    }

    final pet = Pet(
      id: 'pet_${DateTime.now().microsecondsSinceEpoch}_1',
      name: name,
    );
    await _petRepository.addPet(pet);
    await _petRepository.selectPet(pet.id);
    return const PetActionResult.success();
  }

  /// Adopts an additional pet (FR-PET-07) or a free replacement pet (FR-PET-08).
  Future<PetActionResult> adoptPet(String rawName) async {
    final pets = _petRepository.getPets();
    final isFreeReplacement = pets.isEmpty;

    if (!isFreeReplacement) {
      final eligibility = validateEligibility();
      if (!eligibility.isSuccess) return eligibility;
    }

    final name = rawName.trim();
    if (name.length < GameRules.minPetNameLength ||
        name.length > GameRules.maxPetNameLength) {
      return const PetActionResult.rejected(GameRules.msgInvalidPetName);
    }

    final isDuplicate = pets.any(
      (p) => p.name.toLowerCase() == name.toLowerCase(),
    );
    if (isDuplicate) {
      return const PetActionResult.rejected(GameRules.msgInvalidPetName);
    }

    final newPet = Pet(
      id: 'pet_${DateTime.now().microsecondsSinceEpoch}_${pets.length + 1}',
      name: name,
    );

    if (!isFreeReplacement) {
      await _walletRepository.addTransaction(
        hour: _gameClockRepository.currentHour,
        amount: -GameRules.adoptCost,
        description: GameRules.txAdopt(name),
      );
    }

    await _petRepository.addPet(newPet);
    await _petRepository.selectPet(newPet.id);

    final totalPets = _petRepository.getPets().length;
    await _achievementEvaluator.onPetAdopted(totalPets: totalPets);

    return PetActionResult.success(
      message: isFreeReplacement
          ? 'Berhasil mengadopsi $name secara gratis!'
          : 'Berhasil mengadopsi $name!',
    );
  }
}
