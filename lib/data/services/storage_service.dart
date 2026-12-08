import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _transactionsKey = 'piaraku_transactions';
  static const String _inventoryKey = 'piaraku_inventory';
  static const String _inventoryInitKey = 'piaraku_inventory_initialized';

  Future<void> saveTransactions(List<JsonMap> transactions) async {
    await _prefs.setString(_transactionsKey, jsonEncode(transactions));
  }

  List<JsonMap> loadTransactions() {
    final raw = _prefs.getString(_transactionsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => JsonMap.from(e as Map)).toList();
  }

  bool get isInventoryInitialized => _prefs.getBool(_inventoryInitKey) ?? false;

  Future<void> setInventoryInitialized() async {
    await _prefs.setBool(_inventoryInitKey, true);
  }

  Future<void> saveInventory(List<JsonMap> items) async {
    await _prefs.setString(_inventoryKey, jsonEncode(items));
  }

  List<JsonMap> loadInventory() {
    final raw = _prefs.getString(_inventoryKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => JsonMap.from(e as Map)).toList();
  }
}
