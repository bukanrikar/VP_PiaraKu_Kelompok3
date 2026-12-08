import '../../constants/game_rules.dart';
import '../../repositories/wallet_repository.dart';

class ClaimAllowanceUseCase {
  ClaimAllowanceUseCase(this._walletRepository);

  final WalletRepository _walletRepository;

  Future<int> execute({required int currentHour}) async {
    if (!_walletRepository.canClaimAllowance(currentHour)) {
      throw StateError('Uang saku hari ini sudah diklaim');
    }

    final currentDay = currentHour ~/ GameRules.hoursPerDay;
    final newStreak = _walletRepository.effectiveStreakAt(currentHour) + 1;
    final reward = _walletRepository.nextAllowanceAmount(currentHour);

    await _walletRepository.claimAllowance(
      hour: currentHour,
      amount: reward,
      claimedDay: currentDay,
      newStreak: newStreak,
    );

    return reward;
  }
}
