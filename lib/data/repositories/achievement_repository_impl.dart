import 'dart:async';
import 'dart:convert';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../services/storage_service.dart';

class AchievementRepositoryImpl implements AchievementRepository {
  AchievementRepositoryImpl({required this._storageService});

  static const _storageKey = 'achievements_v1';
  static const _initialAchievements = <Achievement>[
    Achievement(
      id: GameRules.achievementIdSahabatPertama,
      name: GameRules.achievementNameSahabatPertama,
      description: GameRules.achievementDescSahabatPertama,
      rewardCoins: GameRules.achievementRewardSahabatPertama,
    ),
    Achievement(
      id: GameRules.achievementIdDokterHewan,
      name: GameRules.achievementNameDokterHewan,
      description: GameRules.achievementDescDokterHewan,
      rewardCoins: GameRules.achievementRewardDokterHewan,
    ),
    Achievement(
      id: GameRules.achievementIdPenjelajah,
      name: GameRules.achievementNamePenjelajah,
      description: GameRules.achievementDescPenjelajah,
      rewardCoins: GameRules.achievementRewardPenjelajah,
    ),
    Achievement(
      id: GameRules.achievementIdKeluargaBesar,
      name: GameRules.achievementNameKeluargaBesar,
      description: GameRules.achievementDescKeluargaBesar,
      rewardCoins: GameRules.achievementRewardKeluargaBesar,
    ),
    Achievement(
      id: GameRules.achievementIdTumbuhDewasa,
      name: GameRules.achievementNameTumbuhDewasa,
      description: GameRules.achievementDescTumbuhDewasa,
      rewardCoins: GameRules.achievementRewardTumbuhDewasa,
    ),
    Achievement(
      id: GameRules.achievementIdJuragan,
      name: GameRules.achievementNameJuragan,
      description: GameRules.achievementDescJuragan,
      rewardCoins: GameRules.achievementRewardJuragan,
    ),
  ];

  final StorageService _storageService;
  final StreamController<List<Achievement>> _achievementsController =
      StreamController<List<Achievement>>.broadcast();
  final StreamController<Achievement> _unlockedController =
      StreamController<Achievement>.broadcast();
  final Set<String> _unlockingIds = {};

  List<Achievement> _achievements = [];
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;

    final storedAchievements = _storageService.getString(_storageKey);
    if (storedAchievements == null) {
      _achievements = List.of(_initialAchievements);
      await _persist(_achievements);
    } else {
      final decoded = jsonDecode(storedAchievements);
      if (decoded is! List) {
        throw const FormatException('Invalid achievement repository state.');
      }

      final achievements = decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid achievement entry.');
        }
        return Achievement.fromJson(item);
      }).toList();
      _validateAchievements(achievements);
      _achievements = achievements;
    }

    _initialized = true;
    _achievementsController.add(getAchievements());
  }

  @override
  Stream<List<Achievement>> watchAchievements() =>
      _achievementsController.stream;

  @override
  List<Achievement> getAchievements() =>
      List<Achievement>.unmodifiable(_achievements);

  @override
  Stream<Achievement> watchNewlyUnlocked() => _unlockedController.stream;

  @override
  Future<Achievement?> unlockAchievement(String achievementId, int hour) async {
    _ensureInitialized();
    final index = _achievements.indexWhere(
      (achievement) => achievement.id == achievementId,
    );
    if (index == -1) {
      throw ArgumentError.value(achievementId, 'achievementId');
    }
    if (!_unlockingIds.add(achievementId)) return null;

    try {
      final current = _achievements[index];
      if (current.isUnlocked) return null;

      final unlocked = current.copyWith(
        isUnlocked: true,
        unlockedAtHour: hour,
      );
      final nextAchievements = List<Achievement>.of(_achievements)
        ..[index] = unlocked;
      await _persist(nextAchievements);

      _achievements = nextAchievements;
      _achievementsController.add(getAchievements());
      _unlockedController.add(unlocked);
      return unlocked;
    } finally {
      _unlockingIds.remove(achievementId);
    }
  }

  Future<void> _persist(List<Achievement> achievements) async {
    final saved = await _storageService.setString(
      _storageKey,
      jsonEncode(achievements.map((achievement) => achievement.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Failed to persist achievements.');
    }
  }

  void _validateAchievements(List<Achievement> achievements) {
    final ids = achievements.map((achievement) => achievement.id).toSet();
    if (ids.length != _initialAchievements.length ||
        !_initialAchievements.every((achievement) => ids.contains(achievement.id))) {
      throw const FormatException('Stored achievements do not match the catalog.');
    }
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('AchievementRepositoryImpl.init() must be called first.');
    }
  }
}
