import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the New deck dialog remembers on this device.
class DialogSettings {
  static const _codeKey = 'accessCode';
  static const _offlineKey = 'offline';

  Future<({String code, bool offline})> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      return (
        code: await prefs.getString(_codeKey) ?? '',
        offline: await prefs.getBool(_offlineKey) ?? false,
      );
    } catch (error) {
      debugPrint('Could not read settings: $error');
      return (code: '', offline: false);
    }
  }

  Future<void> saveCode(String code) =>
      _save((prefs) => prefs.setString(_codeKey, code));

  Future<void> saveOffline(bool offline) =>
      _save((prefs) => prefs.setBool(_offlineKey, offline));

  Future<void> _save(Future<void> Function(SharedPreferencesAsync) save) async {
    try {
      await save(SharedPreferencesAsync());
    } catch (error) {
      debugPrint('Could not save settings: $error');
    }
  }
}
