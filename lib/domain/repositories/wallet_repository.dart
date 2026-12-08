import '../models/wallet_transaction.dart';

abstract class WalletRepository {
  int get balance;
  List<WalletTransaction> get allTransactions;
  List<WalletTransaction> get recentTransactions;

  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });

  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}
