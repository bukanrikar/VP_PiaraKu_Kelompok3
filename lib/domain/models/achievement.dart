/// Immutable achievement entity (NFR-ARS-11, FR-PCP-01).
class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.rewardCoins,
    this.isUnlocked = false,
    this.unlockedAtHour,
  });

  final String id;
  final String name;
  final String description;
  final int rewardCoins;
  final bool isUnlocked;
  final int? unlockedAtHour;

  Achievement copyWith({
    String? id,
    String? name,
    String? description,
    int? rewardCoins,
    bool? isUnlocked,
    int? unlockedAtHour,
    bool clearUnlockedAtHour = false,
  }) {
    return Achievement(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      rewardCoins: rewardCoins ?? this.rewardCoins,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAtHour: clearUnlockedAtHour
          ? null
          : (unlockedAtHour ?? this.unlockedAtHour),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'rewardCoins': rewardCoins,
      'isUnlocked': isUnlocked,
      'unlockedAtHour': unlockedAtHour,
    };
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      rewardCoins: (json['rewardCoins'] as num).toInt(),
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      unlockedAtHour: (json['unlockedAtHour'] as num?)?.toInt(),
    );
  }
}
