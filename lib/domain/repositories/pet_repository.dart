import 'dart:async';

import '../models/pet.dart';

/// Inter-module contract owning all pet data (NFR-ARS-06, NFR-ARS-07).
/// Implemented by Member 1 (`PetRepositoryImpl`).
abstract class PetRepository {
  Future<void> init();

  Stream<List<Pet>> watchPets();
  List<Pet> getPets();

  /// True once the player has named their initial pet on UI-01.
  /// Remains true if pets later run away so FR-PET-08 free adoption appears on PetScreen.
  Stream<bool> watchHasStartedGame();
  bool get hasStartedGame;

  Stream<String?> watchSelectedPetId();
  String? get selectedPetId;

  Future<void> selectPet(String petId);
  Future<void> savePets(List<Pet> pets);
  Future<void> addPet(Pet pet);
  Future<void> updatePet(Pet pet);
  Future<void> removePet(String petId);
}
