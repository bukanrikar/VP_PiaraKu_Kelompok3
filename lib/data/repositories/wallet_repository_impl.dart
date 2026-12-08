import 'dart:async';
import 'dart:convert';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/wallet_transaction.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../services/storage_service.dart';

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this._storage);

  static const String _storageKey = 'piaraku_wallet_transactions_v1';

  final StorageService _storage;
  final _balanceController = StreamController<int>.broadcast();
  final _txController = StreamController<List<WalletTransaction>>.broadcast();
  List<WalletTransaction> _transactions = [];

  @override
  Future<void> init() async {
    final raw = _storage.getString(_storageKey);
    if (raw != null) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _transactions = decoded
          .map(
            (e) =>
                WalletTransaction.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
    _balanceController.add(balance);
    _txController.add(getTransactions());
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_transactions.map((e) => e.toJson()).toList());
    await _storage.setString(_storageKey, encoded);
  }

  @override
  int get balance =>
      GameRules.initialCoins +
      _transactions.fold<int>(0, (sum, tx) => sum + tx.amount);

  @override
  Stream<int> watchBalance() => _balanceController.stream;

  @override
  List<WalletTransaction> getTransactions() =>
      List.unmodifiable(_transactions.reversed);

  @override
  Stream<List<WalletTransaction>> watchTransactions() => _txController.stream;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    if (balance + amount < 0) {
      throw const InsufficientCoinsException();
    }

    _transactions = [
      ..._transactions,
      WalletTransaction(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}_${_transactions.length + 1}',
        hour: hour,
        amount: amount,
        description: description,
      ),
    ];

    await _persist();
    _balanceController.add(balance);
    _txController.add(getTransactions());
  }
}
