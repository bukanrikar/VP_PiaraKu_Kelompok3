import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/models/achievement.dart';
import '../../../domain/repositories/achievement_repository.dart';

class AchievementViewState {
  AchievementViewState({
    List<Achievement> achievements = const [],
    this.errorMessage,
  }) : achievements = List.unmodifiable(achievements);

  final List<Achievement> achievements;
  final String? errorMessage;

  AchievementViewState copyWith({
    List<Achievement>? achievements,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AchievementViewState(
      achievements: achievements ?? this.achievements,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }
}

class AchievementViewModel extends ChangeNotifier {
  AchievementViewModel({required this._achievementRepository})
    : _state = AchievementViewState(
        achievements: _achievementRepository.getAchievements(),
      ) {
    _subscription = _achievementRepository.watchAchievements().listen(
      (achievements) => _update(
        _state.copyWith(achievements: achievements, clearErrorMessage: true),
      ),
      onError: (Object error) {
        _update(_state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  final AchievementRepository _achievementRepository;
  late final StreamSubscription<List<Achievement>> _subscription;

  AchievementViewState _state;
  bool _disposed = false;

  AchievementViewState get state => _state;

  void _update(AchievementViewState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
