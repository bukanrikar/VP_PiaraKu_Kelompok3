import '../../constants/game_rules.dart';
import '../../repositories/achievement_repository.dart';
import '../../repositories/game_clock_repository.dart';
import '../../repositories/wallet_repository.dart';
import 'pet_action_result.dart';

/// Twist TW-09: Claimable daily allowance with consecutive-day streak bonus
/// (+5/day up to +25).
class ClaimAllowanceUseCase {
  ClaimAllowanceUseCase({
    required this._gameClockRepository,
    required this._walletRepository,
    required this._achievementEvaluator,
  });

  final GameClockRepository _gameClockRepository;
  final WalletRepository _walletRepository;
  final AchievementEvaluator _achievementEvaluator;

  Future<PetActionResult> execute() async {
    final clockState = _gameClockRepository.state;
    if (clockState.currentDay < GameRules.allowanceFirstClaimDay) {
      return const PetActionResult.rejected(
        GameRules.msgAllowanceNotAvailableYet,
      );
    }
    if (!clockState.canClaimAllowanceToday) {
      return const PetActionResult.rejected(
        GameRules.msgAllowanceAlreadyClaimed,
      );
    }

    final amount = clockState.nextClaimAmount;
    final newStreak = clockState.nextClaimStreak;

    await _gameClockRepository.recordAllowanceClaimed(
      clockState.currentDay,
      newStreak,
    );
    await _walletRepository.addTransaction(
      hour: clockState.currentHour,
      amount: amount,
      description: GameRules.txAllowance(),
    );
    await _achievementEvaluator.onBalanceChanged();

    return PetActionResult.success(
      message: 'Uang saku +$amount koin diklaim (Hari ke-${clockState.currentDay})!',
    );
  }
}
