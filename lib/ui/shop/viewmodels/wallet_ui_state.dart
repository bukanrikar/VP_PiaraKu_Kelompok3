import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/wallet_transaction.dart';

class WalletUiState {
  final int balance;
  final List<WalletTransaction> recentTransactions;
  final int currentHour;
  final int currentDay;
  final bool canClaimAllowance;
  final int currentStreak;
  final int nextAllowanceAmount;
  final bool isClaiming;
  final String? errorMessage;
  final String? successMessage;

  const WalletUiState({
    this.balance = GameRules.initialCoins,
    this.recentTransactions = const [],
    this.currentHour = GameRules.initialHour,
    this.currentDay = 1,
    this.canClaimAllowance = false,
    this.currentStreak = 0,
    this.nextAllowanceAmount = GameRules.dailyAllowanceCoins,
    this.isClaiming = false,
    this.errorMessage,
    this.successMessage,
  });

  WalletUiState copyWith({
    int? balance,
    List<WalletTransaction>? recentTransactions,
    int? currentHour,
    int? currentDay,
    bool? canClaimAllowance,
    int? currentStreak,
    int? nextAllowanceAmount,
    bool? isClaiming,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return WalletUiState(
      balance: balance ?? this.balance,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      currentHour: currentHour ?? this.currentHour,
      currentDay: currentDay ?? this.currentDay,
      canClaimAllowance: canClaimAllowance ?? this.canClaimAllowance,
      currentStreak: currentStreak ?? this.currentStreak,
      nextAllowanceAmount: nextAllowanceAmount ?? this.nextAllowanceAmount,
      isClaiming: isClaiming ?? this.isClaiming,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}
