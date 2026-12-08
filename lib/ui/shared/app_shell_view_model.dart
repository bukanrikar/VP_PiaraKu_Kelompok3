import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/repositories/wallet_repository.dart';

/// Shared ViewModel for the app shell, global AppBar, onboarding switch,
/// and UI-07 achievement unlock banner.
class AppShellViewModel extends ChangeNotifier {
  AppShellViewModel({
    required this._walletRepository,
    required this._gameClockRepository,
    required this._achievementRepository,
    required this._petRepository,
  }) {
    _coins = _walletRepository.balance;
    _currentHour = _gameClockRepository.currentHour;
    _hasStartedGame = _petRepository.hasStartedGame;

    _subscriptions.addAll([
      _walletRepository.watchBalance().listen((balance) {
        _coins = balance;
        notifyListeners();
      }),
      _gameClockRepository.watchCurrentHour().listen((hour) {
        _currentHour = hour;
        notifyListeners();
      }),
      _petRepository.watchHasStartedGame().listen((started) {
        _hasStartedGame = started;
        notifyListeners();
      }),
      _achievementRepository.watchNewlyUnlocked().listen((achievement) {
        _bannerAchievement = achievement;
        notifyListeners();
      }),
    ]);
  }

  final WalletRepository _walletRepository;
  final GameClockRepository _gameClockRepository;
  final AchievementRepository _achievementRepository;
  final PetRepository _petRepository;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  int _coins = GameRules.initialCoins;
  int _currentHour = GameRules.initialHour;
  bool _hasStartedGame = false;
  Achievement? _bannerAchievement;

  int get coins => _coins;
  int get currentHour => _currentHour;
  int get currentDay => GameRules.dayFromHour(_currentHour);
  bool get hasStartedGame => _hasStartedGame;
  Achievement? get bannerAchievement => _bannerAchievement;

  void dismissBanner() {
    if (_bannerAchievement == null) return;
    _bannerAchievement = null;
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
