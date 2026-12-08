import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/wallet_transaction.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../services/storage_service.dart';

class WalletRepositoryImpl extends ChangeNotifier implements WalletRepository {
  WalletRepositoryImpl(this._storageService) {
    final saved = _storageService.loadTransactions();
    _transactions.addAll(saved.map(WalletTransaction.fromJson));
    _lastAllowanceDay = _storageService.lastAllowanceDay;
    _allowanceStreak = _storageService.allowanceStreak;
  }

  final StorageService _storageService;
  final List<WalletTransaction> _transactions = [];
  int? _lastAllowanceDay;
  int _allowanceStreak = 0;

  @override
  int get balance =>
      GameRules.initialCoins +
      _transactions.fold(0, (sum, tx) => sum + tx.amount);

  @override
  List<WalletTransaction> get allTransactions =>
      List.unmodifiable(_transactions);

  @override
  List<WalletTransaction> get recentTransactions =>
      _transactions.reversed.take(20).toList();

  @override
  int? get lastAllowanceDay => _lastAllowanceDay;

  @override
  int get allowanceStreak => _allowanceStreak;

  @override
  bool canClaimAllowance(int currentHour) {
    final currentDay = currentHour ~/ GameRules.hoursPerDay;
    return _lastAllowanceDay != currentDay;
  }

  @override
  int effectiveStreakAt(int currentHour) {
    final currentDay = currentHour ~/ GameRules.hoursPerDay;
    if (_lastAllowanceDay == currentDay ||
        _lastAllowanceDay == currentDay - 1) {
      return _allowanceStreak;
    }
    return 0;
  }

  @override
  int nextAllowanceAmount(int currentHour) {
    final nextStreak = canClaimAllowance(currentHour)
        ? effectiveStreakAt(currentHour) + 1
        : _allowanceStreak + 1;
    final bonus = ((nextStreak - 1) * GameRules.allowanceStreakBonus).clamp(
      0,
      GameRules.maxAllowanceStreakBonus,
    );
    return GameRules.baseAllowance + bonus;
  }

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    if (balance + amount < 0) {
      throw StateError(GameRules.errInsufficientCoins);
    }
    _transactions.add(
      WalletTransaction(hour: hour, amount: amount, description: description),
    );
    await _storageService.saveTransactions(
      _transactions.map((tx) => tx.toJson()).toList(),
    );
    notifyListeners();
  }

  @override
  Future<void> claimAllowance({
    required int hour,
    required int amount,
    required int claimedDay,
    required int newStreak,
  }) async {
    _lastAllowanceDay = claimedDay;
    _allowanceStreak = newStreak;
    await _storageService.saveAllowanceState(
      lastClaimedDay: claimedDay,
      streak: newStreak,
    );

    _transactions.add(
      WalletTransaction(
        hour: hour,
        amount: amount,
        description: GameRules.txAllowance,
      ),
    );
    await _storageService.saveTransactions(
      _transactions.map((tx) => tx.toJson()).toList(),
    );
    notifyListeners();
  }
}
