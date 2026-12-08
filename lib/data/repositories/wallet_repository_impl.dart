import 'package:flutter/foundation.dart';
import '../../domain/constants/game_rules.dart';
import '../../domain/models/wallet_transaction.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../services/storage_service.dart';

class WalletRepositoryImpl extends ChangeNotifier implements WalletRepository {
  WalletRepositoryImpl(this._storageService) {
    final saved = _storageService.loadTransactions();
    _transactions.addAll(saved.map(WalletTransaction.fromJson));
  }

  final StorageService _storageService;
  final List<WalletTransaction> _transactions = [];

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
}
