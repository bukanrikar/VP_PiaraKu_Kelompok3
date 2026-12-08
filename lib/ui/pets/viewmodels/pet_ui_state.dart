import '../../../domain/models/inventory_item.dart';
import '../../../domain/models/pet.dart';

/// Immutable UI state for Module A views (NFR-ARS-11).
class PetUiState {
  const PetUiState({
    this.pets = const [],
    this.selectedPetId,
    this.currentHour = 0,
    this.currentDay = 1,
    this.canClaimAllowance = false,
    this.nextAllowanceAmount = 20,
    this.allowanceStreak = 0,
    this.feedableItems = const [],
    this.hasBola = false,
    this.snackBarMessage,
  });

  final List<Pet> pets;
  final String? selectedPetId;
  final int currentHour;
  final int currentDay;
  final bool canClaimAllowance;
  final int nextAllowanceAmount;
  final int allowanceStreak;
  final List<InventoryItem> feedableItems;
  final bool hasBola;
  final String? snackBarMessage;

  Pet? get selectedPet {
    if (pets.isEmpty) return null;
    if (selectedPetId == null) return pets.first;
    for (final pet in pets) {
      if (pet.id == selectedPetId) return pet;
    }
    return pets.first;
  }

  PetUiState copyWith({
    List<Pet>? pets,
    String? selectedPetId,
    bool clearSelectedPetId = false,
    int? currentHour,
    int? currentDay,
    bool? canClaimAllowance,
    int? nextAllowanceAmount,
    int? allowanceStreak,
    List<InventoryItem>? feedableItems,
    bool? hasBola,
    String? snackBarMessage,
    bool clearSnackBarMessage = false,
  }) {
    return PetUiState(
      pets: pets ?? this.pets,
      selectedPetId:
          clearSelectedPetId ? null : (selectedPetId ?? this.selectedPetId),
      currentHour: currentHour ?? this.currentHour,
      currentDay: currentDay ?? this.currentDay,
      canClaimAllowance: canClaimAllowance ?? this.canClaimAllowance,
      nextAllowanceAmount: nextAllowanceAmount ?? this.nextAllowanceAmount,
      allowanceStreak: allowanceStreak ?? this.allowanceStreak,
      feedableItems: feedableItems ?? this.feedableItems,
      hasBola: hasBola ?? this.hasBola,
      snackBarMessage: clearSnackBarMessage
          ? null
          : (snackBarMessage ?? this.snackBarMessage),
    );
  }
}
