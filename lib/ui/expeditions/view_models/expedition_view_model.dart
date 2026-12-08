import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/expedition.dart';
import '../../../domain/models/pending_reward.dart';
import '../../../domain/models/pet.dart';
import '../../../domain/repositories/expedition_repository.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/pet_repository.dart';
import '../../../domain/use_cases/expeditions/claim_reward_use_case.dart';
import '../../../domain/use_cases/expeditions/start_expedition_use_case.dart';

class ExpeditionViewState {
  const ExpeditionViewState({
    this.destinations = const [],
    this.isLoadingDestinations = false,
    this.loadError,
    this.pets = const [],
    this.selectedPetId,
    this.activeExpeditions = const [],
    this.pendingRewards = const [],
    this.currentHour = GameRules.initialHour,
    this.isStartingExpedition = false,
    this.claimingRewardIds = const {},
    this.actionError,
  });

  final List<ExpeditionDestination> destinations;
  final bool isLoadingDestinations;
  final String? loadError;
  final List<Pet> pets;
  final String? selectedPetId;
  final List<Expedition> activeExpeditions;
  final List<PendingReward> pendingRewards;
  final int currentHour;
  final bool isStartingExpedition;
  final Set<String> claimingRewardIds;
  final String? actionError;

  ExpeditionViewState copyWith({
    List<ExpeditionDestination>? destinations,
    bool? isLoadingDestinations,
    String? loadError,
    bool clearLoadError = false,
    List<Pet>? pets,
    String? selectedPetId,
    bool clearSelectedPetId = false,
    List<Expedition>? activeExpeditions,
    List<PendingReward>? pendingRewards,
    int? currentHour,
    bool? isStartingExpedition,
    Set<String>? claimingRewardIds,
    String? actionError,
    bool clearActionError = false,
  }) {
    return ExpeditionViewState(
      destinations: List.unmodifiable(destinations ?? this.destinations),
      isLoadingDestinations:
          isLoadingDestinations ?? this.isLoadingDestinations,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      pets: List.unmodifiable(pets ?? this.pets),
      selectedPetId: clearSelectedPetId
          ? null
          : (selectedPetId ?? this.selectedPetId),
      activeExpeditions: List.unmodifiable(
        activeExpeditions ?? this.activeExpeditions,
      ),
      pendingRewards: List.unmodifiable(pendingRewards ?? this.pendingRewards),
      currentHour: currentHour ?? this.currentHour,
      isStartingExpedition: isStartingExpedition ?? this.isStartingExpedition,
      claimingRewardIds: Set.unmodifiable(
        claimingRewardIds ?? this.claimingRewardIds,
      ),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }
}

class ExpeditionViewModel extends ChangeNotifier {
  ExpeditionViewModel({
    required ExpeditionRepository expeditionRepository,
    required PetRepository petRepository,
    required GameClockRepository gameClockRepository,
    required this._startExpeditionUseCase,
    required this._claimRewardUseCase,
  }) : _expeditionRepository = expeditionRepository,
       _petRepository = petRepository,
       _gameClockRepository = gameClockRepository,
       _state = ExpeditionViewState(
         pets: petRepository.getPets(),
         selectedPetId: petRepository.selectedPetId,
         activeExpeditions: expeditionRepository.getActiveExpeditions(),
         pendingRewards: expeditionRepository.getPendingRewards(),
         currentHour: gameClockRepository.currentHour,
       ) {
    _subscriptions.addAll([
      _petRepository.watchPets().listen(
        (pets) => _update(_state.copyWith(pets: pets)),
      ),
      _petRepository.watchSelectedPetId().listen(
        (petId) => _update(
          _state.copyWith(
            selectedPetId: petId,
            clearSelectedPetId: petId == null,
          ),
        ),
      ),
      _expeditionRepository.watchActiveExpeditions().listen(
        (expeditions) =>
            _update(_state.copyWith(activeExpeditions: expeditions)),
      ),
      _expeditionRepository.watchPendingRewards().listen(
        (rewards) => _update(_state.copyWith(pendingRewards: rewards)),
      ),
      _gameClockRepository.watchCurrentHour().listen(
        (hour) => _update(_state.copyWith(currentHour: hour)),
      ),
    ]);
    unawaited(loadDestinations());
  }

  final ExpeditionRepository _expeditionRepository;
  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final StartExpeditionUseCase _startExpeditionUseCase;
  final ClaimRewardUseCase _claimRewardUseCase;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  ExpeditionViewState _state;
  bool _disposed = false;

  ExpeditionViewState get state => _state;

  Future<void> loadDestinations() async {
    _update(_state.copyWith(isLoadingDestinations: true, clearLoadError: true));
    try {
      final destinations = await _expeditionRepository.fetchDestinations();
      _update(
        _state.copyWith(
          destinations: destinations,
          isLoadingDestinations: false,
        ),
      );
    } on Exception {
      _update(
        _state.copyWith(
          isLoadingDestinations: false,
          loadError: GameRules.msgExpeditionUnavailable,
        ),
      );
    }
  }

  Future<void> selectPet(String petId) async {
    _update(_state.copyWith(clearActionError: true));
    await _petRepository.selectPet(petId);
  }

  Future<void> startExpedition(String destinationId) async {
    if (_state.isStartingExpedition) return;
    final petId = _state.selectedPetId;
    if (petId == null) {
      _update(
        _state.copyWith(actionError: 'Pilih peliharaan terlebih dahulu.'),
      );
      return;
    }
    final destination = _destinationById(destinationId);

    _update(
      _state.copyWith(isStartingExpedition: true, clearActionError: true),
    );
    try {
      await _startExpeditionUseCase(petId: petId, destination: destination);
    } on ExpeditionRuleException catch (error) {
      _update(_state.copyWith(actionError: error.message));
    } on Exception catch (error) {
      _update(_state.copyWith(actionError: error.toString()));
    } finally {
      _update(_state.copyWith(isStartingExpedition: false));
    }
  }

  Future<void> claimReward(String pendingRewardId) async {
    if (_state.claimingRewardIds.contains(pendingRewardId)) return;
    final claiming = {..._state.claimingRewardIds, pendingRewardId};
    _update(
      _state.copyWith(claimingRewardIds: claiming, clearActionError: true),
    );
    try {
      await _claimRewardUseCase(pendingRewardId: pendingRewardId);
    } on ClaimRewardException catch (error) {
      _update(_state.copyWith(actionError: error.message));
    } on Exception catch (error) {
      _update(_state.copyWith(actionError: error.toString()));
    } finally {
      final remaining = {..._state.claimingRewardIds}..remove(pendingRewardId);
      _update(_state.copyWith(claimingRewardIds: remaining));
    }
  }

  void clearActionError() {
    _update(_state.copyWith(clearActionError: true));
  }

  ExpeditionDestination _destinationById(String destinationId) {
    for (final destination in _state.destinations) {
      if (destination.id == destinationId) return destination;
    }
    throw ArgumentError.value(destinationId, 'destinationId');
  }

  void _update(ExpeditionViewState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
