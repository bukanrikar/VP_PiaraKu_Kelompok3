import 'pet.dart';

/// Immutable expedition destination entity from ExpeditionService (NFR-ARS-11).
class ExpeditionDestination {
  const ExpeditionDestination({
    required this.id,
    required this.name,
    required this.durationHours,
    required this.minEnergy,
    required this.energyCost,
    required this.minStage,
    required this.coinMin,
    required this.coinMax,
  });

  final String id;
  final String name;
  final int durationHours;
  final int minEnergy;
  final int energyCost;
  final PetStage minStage;
  final int coinMin;
  final int coinMax;

  ExpeditionDestination copyWith({
    String? id,
    String? name,
    int? durationHours,
    int? minEnergy,
    int? energyCost,
    PetStage? minStage,
    int? coinMin,
    int? coinMax,
  }) {
    return ExpeditionDestination(
      id: id ?? this.id,
      name: name ?? this.name,
      durationHours: durationHours ?? this.durationHours,
      minEnergy: minEnergy ?? this.minEnergy,
      energyCost: energyCost ?? this.energyCost,
      minStage: minStage ?? this.minStage,
      coinMin: coinMin ?? this.coinMin,
      coinMax: coinMax ?? this.coinMax,
    );
  }

  factory ExpeditionDestination.fromServiceMap(Map<String, dynamic> map) {
    final stageStr = map['minStage'] as String;
    final minStage = switch (stageStr) {
      'dewasa' => PetStage.dewasa,
      'remaja' => PetStage.remaja,
      _ => PetStage.bayi,
    };
    return ExpeditionDestination(
      id: map['id'] as String,
      name: map['name'] as String,
      durationHours: (map['hours'] as num).toInt(),
      minEnergy: (map['minEnergy'] as num).toInt(),
      energyCost: (map['energyCost'] as num).toInt(),
      minStage: minStage,
      coinMin: (map['coinMin'] as num).toInt(),
      coinMax: (map['coinMax'] as num).toInt(),
    );
  }
}

/// Immutable running expedition entity (NFR-ARS-11).
class Expedition {
  const Expedition({
    required this.id,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.startHour,
    required this.endHour,
  });

  final String id;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int startHour;
  final int endHour;

  int remainingHours(int currentHour) =>
      (endHour - currentHour).clamp(0, endHour - startHour);

  Expedition copyWith({
    String? id,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? startHour,
    int? endHour,
  }) {
    return Expedition(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'petId': petId,
      'petName': petName,
      'destinationId': destinationId,
      'destinationName': destinationName,
      'startHour': startHour,
      'endHour': endHour,
    };
  }

  factory Expedition.fromJson(Map<String, dynamic> json) {
    return Expedition(
      id: json['id'] as String,
      petId: json['petId'] as String,
      petName: json['petName'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
      startHour: (json['startHour'] as num).toInt(),
      endHour: (json['endHour'] as num).toInt(),
    );
  }
}
