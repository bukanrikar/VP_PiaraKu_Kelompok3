import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/wallet_transaction.dart';

class WalletUiState {
  final int balance;
  final List<WalletTransaction> recentTransactions;
  final int currentHour;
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
    this.canClaimAllowance = true,
    this.currentStreak = 0,
    this.nextAllowanceAmount = GameRules.baseAllowance,
    this.isClaiming = false,
    this.errorMessage,
    this.successMessage,
  });

  WalletUiState copyWith({
    int? balance,
    List<WalletTransaction>? recentTransactions,
    int? currentHour,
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
