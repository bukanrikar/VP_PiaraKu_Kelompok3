import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/inventory_repository.dart';
import '../../../domain/repositories/pet_repository.dart';
import '../../../domain/use_cases/pets/adopt_pet_use_case.dart';
import '../../../domain/use_cases/pets/advance_time_use_case.dart';
import '../../../domain/use_cases/pets/claim_allowance_use_case.dart';
import '../../../domain/use_cases/pets/feed_pet_use_case.dart';
import '../../../domain/use_cases/pets/pet_action_result.dart';
import '../../../domain/use_cases/pets/play_pet_use_case.dart';
import '../../../domain/use_cases/pets/sleep_pet_use_case.dart';
import 'pet_ui_state.dart';

/// ViewModel for UI-01 (`FirstNameScreen`) and UI-02 (`PetScreen`).
/// Receives all dependencies via constructor (NFR-ARS-03).
class PetViewModel extends ChangeNotifier {
  PetViewModel({
    required this._petRepository,
    required this._gameClockRepository,
    required this._inventoryRepository,
    required this._feedPetUseCase,
    required this._playPetUseCase,
    required this._sleepPetUseCase,
    required this._advanceTimeUseCase,
    required this._adoptPetUseCase,
    required this._claimAllowanceUseCase,
  }) {
    _syncFromRepositories();
    _subscriptions.addAll([
      _petRepository.watchPets().listen((_) => _syncAndNotify()),
      _petRepository.watchSelectedPetId().listen((_) => _syncAndNotify()),
      _gameClockRepository.watchState().listen((_) => _syncAndNotify()),
      _inventoryRepository.watchInventory().listen((_) => _syncAndNotify()),
    ]);
  }

  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final InventoryRepository _inventoryRepository;
  final FeedPetUseCase _feedPetUseCase;
  final PlayPetUseCase _playPetUseCase;
  final SleepPetUseCase _sleepPetUseCase;
  final AdvanceTimeUseCase _advanceTimeUseCase;
  final AdoptPetUseCase _adoptPetUseCase;
  final ClaimAllowanceUseCase _claimAllowanceUseCase;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  PetUiState _state = const PetUiState();

  PetUiState get state => _state;

  void _syncFromRepositories() {
    final pets = _petRepository.getPets();
    final clockState = _gameClockRepository.state;
    final inventory = _inventoryRepository.getInventory();
    final feedable = inventory
        .where((item) => item.isUsableForFeed && item.quantity > 0)
        .toList();
    final hasBola = _inventoryRepository.hasItem(GameRules.itemIdBola);

    _state = _state.copyWith(
      pets: pets,
      selectedPetId: _petRepository.selectedPetId,
      clearSelectedPetId: _petRepository.selectedPetId == null,
      currentHour: clockState.currentHour,
      currentDay: clockState.currentDay,
      canClaimAllowance: clockState.canClaimAllowanceToday,
      nextAllowanceAmount: clockState.nextClaimAmount,
      allowanceStreak: clockState.allowanceStreak,
      feedableItems: feedable,
      hasBola: hasBola,
    );
  }

  void _syncAndNotify() {
    _syncFromRepositories();
    notifyListeners();
  }

  Future<void> selectPet(String petId) async {
    await _petRepository.selectPet(petId);
  }

  Future<bool> createFirstPet(String name) async {
    final result = await _adoptPetUseCase.createFirstPet(name);
    _handleResult(result);
    return result.isSuccess;
  }

  Future<void> feedSelectedPet(String itemId) async {
    final pet = _state.selectedPet;
    if (pet == null) return;
    final result = await _feedPetUseCase.execute(pet: pet, itemId: itemId);
    _handleResult(result);
  }

  Future<void> playSelectedPet() async {
    final pet = _state.selectedPet;
    if (pet == null) return;
    final result = await _playPetUseCase.execute(pet);
    _handleResult(result);
  }

  Future<void> sleepSelectedPet() async {
    final pet = _state.selectedPet;
    if (pet == null) return;
    final result = await _sleepPetUseCase.execute(pet);
    _handleResult(result);
  }

  Future<void> skipOneHour() async {
    final result = await _advanceTimeUseCase.execute(hours: 1);
    _handleResult(result);
  }

  Future<void> claimAllowance() async {
    final result = await _claimAllowanceUseCase.execute();
    _handleResult(result);
  }

  bool validateCanOpenAdoptDialog() {
    final result = _adoptPetUseCase.validateEligibility();
    if (!result.isSuccess && result.message != null) {
      _state = _state.copyWith(snackBarMessage: result.message);
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<bool> adoptPet(String name) async {
    final result = await _adoptPetUseCase.adoptPet(name);
    _handleResult(result);
    return result.isSuccess;
  }

  void clearSnackBar() {
    if (_state.snackBarMessage == null) return;
    _state = _state.copyWith(clearSnackBarMessage: true);
    notifyListeners();
  }

  void _handleResult(PetActionResult result) {
    _syncFromRepositories();
    String? message;
    if (result.runawayMessages.isNotEmpty) {
      message = result.runawayMessages.join('\n');
    } else if (!result.isSuccess || result.message != null) {
      message = result.message;
    }

    if (message != null) {
      _state = _state.copyWith(snackBarMessage: message);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }
}
