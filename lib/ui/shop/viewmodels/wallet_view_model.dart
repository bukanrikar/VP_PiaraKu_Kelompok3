import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/repositories/wallet_repository.dart';
import '../../../domain/use_cases/shop/claim_allowance_use_case.dart';
import 'wallet_ui_state.dart';

class WalletViewModel extends ChangeNotifier {
  WalletViewModel({
    required WalletRepository walletRepository,
    required ClaimAllowanceUseCase claimAllowanceUseCase,
    int initialHour = GameRules.initialHour,
  }) : _walletRepository = walletRepository,
       _claimAllowanceUseCase = claimAllowanceUseCase,
       _state = WalletUiState(
         balance: walletRepository.balance,
         recentTransactions: walletRepository.recentTransactions,
         currentHour: initialHour,
         canClaimAllowance: walletRepository.canClaimAllowance(initialHour),
         currentStreak: walletRepository.effectiveStreakAt(initialHour),
         nextAllowanceAmount: walletRepository.nextAllowanceAmount(initialHour),
       ) {
    _walletRepository.addListener(_syncFromRepository);
  }

  final WalletRepository _walletRepository;
  final ClaimAllowanceUseCase _claimAllowanceUseCase;

  WalletUiState _state;
  WalletUiState get state => _state;

  void _syncFromRepository() {
    final hour = _state.currentHour;
    _state = _state.copyWith(
      balance: _walletRepository.balance,
      recentTransactions: _walletRepository.recentTransactions,
      canClaimAllowance: _walletRepository.canClaimAllowance(hour),
      currentStreak: _walletRepository.effectiveStreakAt(hour),
      nextAllowanceAmount: _walletRepository.nextAllowanceAmount(hour),
    );
    notifyListeners();
  }

  void syncCurrentHour(int hour) {
    if (_state.currentHour == hour) return;
    _state = _state.copyWith(
      currentHour: hour,
      canClaimAllowance: _walletRepository.canClaimAllowance(hour),
      currentStreak: _walletRepository.effectiveStreakAt(hour),
      nextAllowanceAmount: _walletRepository.nextAllowanceAmount(hour),
    );
    notifyListeners();
  }

  void clearMessages() {
    if (_state.errorMessage == null && _state.successMessage == null) return;
    _state = _state.copyWith(clearError: true, clearSuccess: true);
    notifyListeners();
  }

  Future<void> claimAllowance({int? hour}) async {
    if (_state.isClaiming) return;
    final activeHour = hour ?? _state.currentHour;

    _state = _state.copyWith(
      isClaiming: true,
      clearError: true,
      clearSuccess: true,
    );
    notifyListeners();

    try {
      final reward = await _claimAllowanceUseCase.execute(
        currentHour: activeHour,
      );
      _state = _state.copyWith(
        isClaiming: false,
        canClaimAllowance: _walletRepository.canClaimAllowance(activeHour),
        currentStreak: _walletRepository.effectiveStreakAt(activeHour),
        nextAllowanceAmount: _walletRepository.nextAllowanceAmount(activeHour),
        successMessage: 'Berhasil klaim uang saku +$reward koin!',
      );
    } catch (e) {
      final message = e.toString().replaceFirst('Bad state: ', '');
      _state = _state.copyWith(isClaiming: false, errorMessage: message);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _walletRepository.removeListener(_syncFromRepository);
    super.dispose();
  }
}
