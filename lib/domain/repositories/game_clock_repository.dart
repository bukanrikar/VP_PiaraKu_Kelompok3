import 'dart:async';
import 'dart:math';

import '../constants/game_rules.dart';

/// Immutable snapshot of the simulated clock and TW-09 claimable allowance state.
class GameClockState {
  const GameClockState({
    required this.currentHour,
    this.lastAllowanceClaimedDay,
    this.allowanceStreak = 0,
  });

  final int currentHour;
  final int? lastAllowanceClaimedDay;
  final int allowanceStreak;

  int get currentDay => GameRules.dayFromHour(currentHour);

  /// TW-09: Allowance starts on Day 2 (Hour 24+) and can be claimed once per day.
  bool get canClaimAllowanceToday =>
      currentDay >= GameRules.allowanceFirstClaimDay &&
      lastAllowanceClaimedDay != currentDay;

  /// Next streak day count if claimed today.
  int get nextClaimStreak =>
      lastAllowanceClaimedDay == currentDay - 1 ? allowanceStreak + 1 : 1;

  /// TW-09: Base 20 + 5 per consecutive day (0 on 1st claim), capped at +25.
  int get nextClaimAmount {
    final streakBonus = min(
      (nextClaimStreak - 1) * GameRules.allowanceStreakBonusPerDay,
      GameRules.allowanceMaxStreakBonus,
    );
    return GameRules.dailyAllowanceCoins + streakBonus;
  }

  GameClockState copyWith({
    int? currentHour,
    int? lastAllowanceClaimedDay,
    bool clearLastAllowanceClaimedDay = false,
    int? allowanceStreak,
  }) {
    return GameClockState(
      currentHour: currentHour ?? this.currentHour,
      lastAllowanceClaimedDay: clearLastAllowanceClaimedDay
          ? null
          : (lastAllowanceClaimedDay ?? this.lastAllowanceClaimedDay),
      allowanceStreak: allowanceStreak ?? this.allowanceStreak,
    );
  }
}

/// Inter-module contract owning the simulated game clock (NFR-ARS-06, NFR-ARS-07).
/// Implemented by Member 1 (`GameClockRepositoryImpl`).
abstract class GameClockRepository {
  Future<void> init();

  Stream<int> watchCurrentHour();
  int get currentHour;
  int get currentDay;

  Stream<GameClockState> watchState();
  GameClockState get state;

  Future<void> setHour(int hour);
  Future<void> recordAllowanceClaimed(int day, int newStreak);
}
