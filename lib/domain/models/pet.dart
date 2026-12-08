import '../constants/game_rules.dart';

/// Derived health status of a pet (NFR-ARS-08: never stored as a field).
enum PetStatus {
  sakit('Sakit'),
  lapar('Lapar'),
  lelah('Lelah'),
  sehat('Sehat');

  const PetStatus(this.label);
  final String label;
}

/// Derived growth stage of a pet (NFR-ARS-08: never stored as a field).
enum PetStage {
  bayi('Bayi', GameRules.playCoinsBaby),
  remaja('Remaja', GameRules.playCoinsTeen),
  dewasa('Dewasa', GameRules.playCoinsAdult);

  const PetStage(this.label, this.playCoins);
  final String label;
  final int playCoins;
}

/// Immutable pet entity (NFR-ARS-11).
class Pet {
  const Pet({
    required this.id,
    required this.name,
    this.hunger = GameRules.initialPetHunger,
    this.happiness = GameRules.initialPetHappiness,
    this.energy = GameRules.initialPetEnergy,
    this.ageHours = GameRules.initialPetAge,
    this.carePoints = GameRules.initialPetCarePoints,
    this.consecutiveSickHours = 0,
    this.lastVitaminDay,
    this.expeditionEndHour,
  });

  final String id;
  final String name;
  final int hunger;
  final int happiness;
  final int energy;
  final int ageHours;
  final int carePoints;
  final int consecutiveSickHours;
  final int? lastVitaminDay;
  final int? expeditionEndHour;

  bool get isOnExpedition => expeditionEndHour != null;
  bool get isAtHome => expeditionEndHour == null;

  /// Derived status checked top-to-bottom per Section 3.3.
  PetStatus get status {
    if (hunger >= GameRules.sickHungerThreshold ||
        happiness <= GameRules.sickHappinessThreshold) {
      return PetStatus.sakit;
    }
    if (hunger >= GameRules.hungryHungerThreshold) {
      return PetStatus.lapar;
    }
    if (energy <= GameRules.tiredEnergyThreshold) {
      return PetStatus.lelah;
    }
    return PetStatus.sehat;
  }

  /// Derived growth stage per Section 3.3.
  PetStage get stage {
    if (ageHours >= GameRules.adultMinAgeHours &&
        carePoints >= GameRules.adultMinCarePoints) {
      return PetStage.dewasa;
    }
    if (ageHours >= GameRules.teenMinAgeHours) {
      return PetStage.remaja;
    }
    return PetStage.bayi;
  }

  Pet copyWith({
    String? id,
    String? name,
    int? hunger,
    int? happiness,
    int? energy,
    int? ageHours,
    int? carePoints,
    int? consecutiveSickHours,
    int? lastVitaminDay,
    bool clearLastVitaminDay = false,
    int? expeditionEndHour,
    bool clearExpeditionEndHour = false,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      hunger: GameRules.clampStat(hunger ?? this.hunger),
      happiness: GameRules.clampStat(happiness ?? this.happiness),
      energy: GameRules.clampStat(energy ?? this.energy),
      ageHours: ageHours ?? this.ageHours,
      carePoints: carePoints ?? this.carePoints,
      consecutiveSickHours: consecutiveSickHours ?? this.consecutiveSickHours,
      lastVitaminDay:
          clearLastVitaminDay ? null : (lastVitaminDay ?? this.lastVitaminDay),
      expeditionEndHour: clearExpeditionEndHour
          ? null
          : (expeditionEndHour ?? this.expeditionEndHour),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'hunger': hunger,
      'happiness': happiness,
      'energy': energy,
      'ageHours': ageHours,
      'carePoints': carePoints,
      'consecutiveSickHours': consecutiveSickHours,
      'lastVitaminDay': lastVitaminDay,
      'expeditionEndHour': expeditionEndHour,
    };
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as String,
      name: json['name'] as String,
      hunger: GameRules.clampStat((json['hunger'] as num).toInt()),
      happiness: GameRules.clampStat((json['happiness'] as num).toInt()),
      energy: GameRules.clampStat((json['energy'] as num).toInt()),
      ageHours: (json['ageHours'] as num).toInt(),
      carePoints: (json['carePoints'] as num).toInt(),
      consecutiveSickHours: (json['consecutiveSickHours'] as num?)?.toInt() ?? 0,
      lastVitaminDay: (json['lastVitaminDay'] as num?)?.toInt(),
      expeditionEndHour: (json['expeditionEndHour'] as num?)?.toInt(),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Pet &&
            other.id == id &&
            other.name == name &&
            other.hunger == hunger &&
            other.happiness == happiness &&
            other.energy == energy &&
            other.ageHours == ageHours &&
            other.carePoints == carePoints &&
            other.consecutiveSickHours == consecutiveSickHours &&
            other.lastVitaminDay == lastVitaminDay &&
            other.expeditionEndHour == expeditionEndHour;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        hunger,
        happiness,
        energy,
        ageHours,
        carePoints,
        consecutiveSickHours,
        lastVitaminDay,
        expeditionEndHour,
      );
}
