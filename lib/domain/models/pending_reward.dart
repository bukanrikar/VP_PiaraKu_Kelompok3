/// Immutable pending expedition reward waiting to be claimed (NFR-ARS-11).
class PendingReward {
  const PendingReward({
    required this.id,
    required this.expeditionId,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.completedAtHour,
  });

  final String id;
  final String expeditionId;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int completedAtHour;

  PendingReward copyWith({
    String? id,
    String? expeditionId,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? completedAtHour,
  }) {
    return PendingReward(
      id: id ?? this.id,
      expeditionId: expeditionId ?? this.expeditionId,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      completedAtHour: completedAtHour ?? this.completedAtHour,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'expeditionId': expeditionId,
      'petId': petId,
      'petName': petName,
      'destinationId': destinationId,
      'destinationName': destinationName,
      'completedAtHour': completedAtHour,
    };
  }

  factory PendingReward.fromJson(Map<String, dynamic> json) {
    return PendingReward(
      id: json['id'] as String,
      expeditionId: json['expeditionId'] as String,
      petId: json['petId'] as String,
      petName: json['petName'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
      completedAtHour: (json['completedAtHour'] as num).toInt(),
    );
  }
}
