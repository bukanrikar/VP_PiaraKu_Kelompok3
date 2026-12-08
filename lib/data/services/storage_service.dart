import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
typedef JsonMap = Map<String, dynamic>;

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _transactionsKey = 'piaraku_transactions';

  Future<void> saveTransactions(List<JsonMap> transactions) async {
    await _prefs.setString(_transactionsKey, jsonEncode(transactions));
  }

  List<JsonMap> loadTransactions() {
    final raw = _prefs.getString(_transactionsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => JsonMap.from(e as Map)).toList();
  }
}
