import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/wallet_repository.dart';
import '../../../domain/use_cases/pets/claim_allowance_use_case.dart';
import 'wallet_ui_state.dart';

class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required WalletRepository walletRepository,
    required GameClockRepository gameClockRepository,
    required ClaimAllowanceUseCase claimAllowanceUseCase,
  }) : _walletRepository = walletRepository,
       _gameClockRepository = gameClockRepository,
       _claimAllowanceUseCase = claimAllowanceUseCase,
       _state = _buildInitialState(walletRepository, gameClockRepository) {
    _subscriptions.add(
      _walletRepository.watchBalance().listen((_) => _syncState()),
    );
    _subscriptions.add(
      _walletRepository.watchTransactions().listen((_) => _syncState()),
    );
    _subscriptions.add(
      _gameClockRepository.watchState().listen((_) => _syncState()),
    );
  }

  final WalletRepository _walletRepository;
  final GameClockRepository _gameClockRepository;
  final ClaimAllowanceUseCase _claimAllowanceUseCase;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  WalletUiState _state;
  WalletUiState get state => _state;

  static WalletUiState _buildInitialState(
    WalletRepository walletRepo,
    GameClockRepository clockRepo,
  ) {
    final clock = clockRepo.state;
    return WalletUiState(
      balance: walletRepo.balance,
      recentTransactions: walletRepo
          .getTransactions()
          .take(GameRules.walletRecentTransactionsLimit)
          .toList(),
      currentHour: clock.currentHour,
      currentDay: clock.currentDay,
      canClaimAllowance: clock.canClaimAllowanceToday,
      currentStreak: clock.allowanceStreak,
      nextAllowanceAmount: clock.nextClaimAmount,
    );
  }

  void _syncState() {
    final clock = _gameClockRepository.state;
    _state = _state.copyWith(
      balance: _walletRepository.balance,
      recentTransactions: _walletRepository
          .getTransactions()
          .take(GameRules.walletRecentTransactionsLimit)
          .toList(),
      currentHour: clock.currentHour,
      currentDay: clock.currentDay,
      canClaimAllowance: clock.canClaimAllowanceToday,
      currentStreak: clock.allowanceStreak,
      nextAllowanceAmount: clock.nextClaimAmount,
    );
    notifyListeners();
  }

  void clearMessages() {
    if (_state.errorMessage == null && _state.successMessage == null) return;
    _state = _state.copyWith(clearError: true, clearSuccess: true);
    notifyListeners();
  }

  Future<void> claimAllowance() async {
    if (_state.isClaiming) return;
    _state = _state.copyWith(
      isClaiming: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    final prevBalance = _walletRepository.balance;
    final result = await _claimAllowanceUseCase.execute();
    _syncState();

    if (_walletRepository.balance > prevBalance) {
      _state = _state.copyWith(
        isClaiming: false,
        successMessage: result.message,
      );
    } else {
      _state = _state.copyWith(isClaiming: false, errorMessage: result.message);
    }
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
