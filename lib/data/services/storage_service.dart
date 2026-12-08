import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _transactionsKey = 'piaraku_transactions';
  static const String _inventoryKey = 'piaraku_inventory';
  static const String _inventoryInitKey = 'piaraku_inventory_initialized';
  static const String _lastAllowanceDayKey = 'piaraku_last_allowance_day';
  static const String _allowanceStreakKey = 'piaraku_allowance_streak';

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

  int? get lastAllowanceDay => _prefs.getInt(_lastAllowanceDayKey);

  int get allowanceStreak => _prefs.getInt(_allowanceStreakKey) ?? 0;

  Future<void> saveAllowanceState({
    required int lastClaimedDay,
    required int streak,
  }) async {
    await _prefs.setInt(_lastAllowanceDayKey, lastClaimedDay);
    await _prefs.setInt(_allowanceStreakKey, streak);
  }
}
