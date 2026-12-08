import 'dart:async';
import 'dart:convert';

import '../../domain/models/pet.dart';
import '../../domain/repositories/pet_repository.dart';
import '../services/storage_service.dart';

/// Concrete persistence implementation of [PetRepository] (NFR-DAT-01).
class PetRepositoryImpl implements PetRepository {
  PetRepositoryImpl(this._storage);

  static const _petsKey = 'piaraku_pets';
  static const _selectedPetIdKey = 'piaraku_selected_pet_id';
  static const _hasStartedKey = 'piaraku_has_started_game';

  final StorageService _storage;
  final _petsController = StreamController<List<Pet>>.broadcast();
  final _selectedController = StreamController<String?>.broadcast();
  final _startedController = StreamController<bool>.broadcast();

  List<Pet> _pets = [];
  String? _selectedPetId;
  bool _hasStartedGame = false;

  @override
  Future<void> init() async {
    _hasStartedGame = _storage.getBool(_hasStartedKey) ?? false;
    final rawPets = _storage.getString(_petsKey);
    if (rawPets != null && rawPets.isNotEmpty) {
      final decoded = jsonDecode(rawPets) as List<dynamic>;
      _pets = decoded
          .map((e) => Pet.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _pets = [];
    }

    final savedSelected = _storage.getString(_selectedPetIdKey);
    if (savedSelected != null && _pets.any((p) => p.id == savedSelected)) {
      _selectedPetId = savedSelected;
    } else {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
    }

    _petsController.add(getPets());
    _selectedController.add(_selectedPetId);
    _startedController.add(_hasStartedGame);
  }

  @override
  List<Pet> getPets() => List.unmodifiable(_pets);

  @override
  Stream<List<Pet>> watchPets() => _petsController.stream;

  @override
  bool get hasStartedGame => _hasStartedGame;

  @override
  Stream<bool> watchHasStartedGame() => _startedController.stream;

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Stream<String?> watchSelectedPetId() => _selectedController.stream;

  @override
  Future<void> selectPet(String petId) async {
    if (!_pets.any((p) => p.id == petId)) return;
    _selectedPetId = petId;
    await _storage.setString(_selectedPetIdKey, petId);
    _selectedController.add(_selectedPetId);
  }

  @override
  Future<void> savePets(List<Pet> pets) async {
    _pets = List.of(pets);
    await _persistPets();
    if (_pets.isNotEmpty && !_hasStartedGame) {
      _hasStartedGame = true;
      await _storage.setBool(_hasStartedKey, true);
      _startedController.add(true);
    }
    if (_selectedPetId == null || !_pets.any((p) => p.id == _selectedPetId)) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
      await _persistSelectedId();
      _selectedController.add(_selectedPetId);
    }
    _petsController.add(getPets());
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets = [..._pets, pet];
    if (!_hasStartedGame) {
      _hasStartedGame = true;
      await _storage.setBool(_hasStartedKey, true);
      _startedController.add(true);
    }
    _selectedPetId ??= pet.id;
    await _persistPets();
    await _persistSelectedId();
    _selectedController.add(_selectedPetId);
    _petsController.add(getPets());
  }

  @override
  Future<void> updatePet(Pet pet) async {
    _pets = [for (final p in _pets) p.id == pet.id ? pet : p];
    await _persistPets();
    _petsController.add(getPets());
  }

  @override
  Future<void> removePet(String petId) async {
    _pets = _pets.where((p) => p.id != petId).toList();
    await _persistPets();
    if (_selectedPetId == petId) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
      await _persistSelectedId();
      _selectedController.add(_selectedPetId);
    }
    _petsController.add(getPets());
  }

  Future<void> _persistPets() async {
    final encoded = jsonEncode(_pets.map((p) => p.toJson()).toList());
    await _storage.setString(_petsKey, encoded);
  }

  Future<void> _persistSelectedId() async {
    final id = _selectedPetId;
    if (id == null) {
      await _storage.remove(_selectedPetIdKey);
    } else {
      await _storage.setString(_selectedPetIdKey, id);
    }
  }
}
