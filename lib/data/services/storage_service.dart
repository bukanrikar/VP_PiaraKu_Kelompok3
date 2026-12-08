import 'package:shared_preferences/shared_preferences.dart';

/// Shared local persistence wrapper over `shared_preferences` (Section 3.2, NFR-DAT-01).
class StorageService {
  StorageService([SharedPreferences? prefs]) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('StorageService.init() must be called before use.');
    }
    return prefs;
  }

  String? getString(String key) => _instance.getString(key);
  Future<bool> setString(String key, String value) =>
      _instance.setString(key, value);

  int? getInt(String key) => _instance.getInt(key);
  Future<bool> setInt(String key, int value) => _instance.setInt(key, value);

  bool? getBool(String key) => _instance.getBool(key);
  Future<bool> setBool(String key, bool value) =>
      _instance.setBool(key, value);

  Future<bool> remove(String key) => _instance.remove(key);
}
