import '../models/wallet_transaction.dart';

abstract class WalletRepository {
  int get balance;
  List<WalletTransaction> get allTransactions;
  List<WalletTransaction> get recentTransactions;

  int? get lastAllowanceDay;
  int get allowanceStreak;
  bool canClaimAllowance(int currentHour);
  int effectiveStreakAt(int currentHour);
  int nextAllowanceAmount(int currentHour);

  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });

  Future<void> claimAllowance({
    required int hour,
    required int amount,
    required int claimedDay,
    required int newStreak,
  });

  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}
