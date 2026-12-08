import 'dart:async';

import '../models/wallet_transaction.dart';

/// Exception thrown when a coin deduction would make balance negative (FR-TKO-07).
class InsufficientCoinsException implements Exception {
  const InsufficientCoinsException();
}

/// Inter-module contract owning coins and transaction history (NFR-ARS-06, NFR-ARS-07).
/// Balance is computed from [GameRules.initialCoins] + sum of all transactions (FR-TKO-06).
/// Implemented by Member 2 (`WalletRepositoryImpl`).
abstract class WalletRepository {
  Future<void> init();

  Stream<int> watchBalance();
  int get balance;

  Stream<List<WalletTransaction>> watchTransactions();
  List<WalletTransaction> getTransactions();

  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });
}
