import 'dart:async';

import '../../domain/constants/game_rules.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../services/storage_service.dart';

/// Concrete persistence implementation of [GameClockRepository] (NFR-DAT-01).
class GameClockRepositoryImpl implements GameClockRepository {
  GameClockRepositoryImpl(this._storage);

  static const _hourKey = 'piaraku_current_hour';
  static const _lastAllowanceDayKey = 'piaraku_last_allowance_day';
  static const _allowanceStreakKey = 'piaraku_allowance_streak';

  final StorageService _storage;
  final _hourController = StreamController<int>.broadcast();
  final _stateController = StreamController<GameClockState>.broadcast();

  GameClockState _state = const GameClockState(
    currentHour: GameRules.initialHour,
  );

  @override
  Future<void> init() async {
    final hour = _storage.getInt(_hourKey) ?? GameRules.initialHour;
    final lastDay = _storage.getInt(_lastAllowanceDayKey);
    final streak = _storage.getInt(_allowanceStreakKey) ?? 0;
    _state = GameClockState(
      currentHour: hour,
      lastAllowanceClaimedDay: lastDay,
      allowanceStreak: streak,
    );
    _hourController.add(_state.currentHour);
    _stateController.add(_state);
  }

  @override
  int get currentHour => _state.currentHour;

  @override
  int get currentDay => _state.currentDay;

  @override
  GameClockState get state => _state;

  @override
  Stream<int> watchCurrentHour() => _hourController.stream;

  @override
  Stream<GameClockState> watchState() => _stateController.stream;

  @override
  Future<void> setHour(int hour) async {
    _state = _state.copyWith(currentHour: hour);
    await _storage.setInt(_hourKey, hour);
    _hourController.add(_state.currentHour);
    _stateController.add(_state);
  }

  @override
  Future<void> recordAllowanceClaimed(int day, int newStreak) async {
    _state = _state.copyWith(
      lastAllowanceClaimedDay: day,
      allowanceStreak: newStreak,
    );
    await _storage.setInt(_lastAllowanceDayKey, day);
    await _storage.setInt(_allowanceStreakKey, newStreak);
    _stateController.add(_state);
  }
}
