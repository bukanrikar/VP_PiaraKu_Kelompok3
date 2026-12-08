import '../../constants/game_rules.dart';
import '../../models/expedition.dart';
import '../../models/pet.dart';
import '../../repositories/expedition_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/pet_repository.dart';

class ExpeditionRuleException implements Exception {
  const ExpeditionRuleException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StartExpeditionUseCase {
  StartExpeditionUseCase({
    required this._petRepository,
    required this._gameClockRepository,
    required this._expeditionRepository,
  });

  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final ExpeditionRepository _expeditionRepository;

  Future<Expedition> call({
    required String petId,
    required ExpeditionDestination destination,
  }) async {
    final pet = _petRepository.getPets().where((item) => item.id == petId);
    if (pet.isEmpty) {
      throw StateError('Pet $petId does not exist.');
    }
    final selectedPet = pet.first;

    final alreadyExpeditioning =
        selectedPet.isOnExpedition ||
        _expeditionRepository.getActiveExpeditions().any(
          (expedition) => expedition.petId == selectedPet.id,
        );
    if (alreadyExpeditioning) {
      throw const ExpeditionRuleException(GameRules.msgOnExpedition);
    }

    if (selectedPet.stage.index < destination.minStage.index) {
      final message = destination.minStage == PetStage.dewasa
          ? GameRules.msgNeedAdultStage
          : GameRules.msgNeedTeenStage;
      throw ExpeditionRuleException(message);
    }

    if (selectedPet.status == PetStatus.sakit ||
        selectedPet.status == PetStatus.lapar) {
      throw const ExpeditionRuleException(GameRules.msgPetMustBeHealthy);
    }

    if (selectedPet.energy < destination.minEnergy) {
      throw const ExpeditionRuleException(GameRules.msgLowEnergy);
    }

    final startHour = _gameClockRepository.currentHour;
    final expedition = Expedition(
      id: 'exp_${selectedPet.id}_${DateTime.now().microsecondsSinceEpoch}',
      petId: selectedPet.id,
      petName: selectedPet.name,
      destinationId: destination.id,
      destinationName: destination.name,
      startHour: startHour,
      endHour: startHour + destination.durationHours,
    );
    final updatedPet = selectedPet.copyWith(
      energy: selectedPet.energy - destination.energyCost,
      expeditionEndHour: expedition.endHour,
    );

    await _petRepository.updatePet(updatedPet);
    await _expeditionRepository.addExpedition(expedition);
    return expedition;
  }
}
