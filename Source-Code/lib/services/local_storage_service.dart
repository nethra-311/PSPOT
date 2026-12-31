import 'package:shared_preferences/shared_preferences.dart';

/// Thin abstraction over [SharedPreferences] for key-value persistence.
class LocalStorageService {
  const LocalStorageService({Future<SharedPreferences>? preferences})
      : _preferencesFuture = preferences;

  final Future<SharedPreferences>? _preferencesFuture;

  Future<SharedPreferences> _getPreferences() {
    return _preferencesFuture ?? SharedPreferences.getInstance();
  }

  Future<String?> readString(String key) async {
    final prefs = await _getPreferences();
    return prefs.getString(key);
  }

  Future<bool> writeString(String key, String value) async {
    final prefs = await _getPreferences();
    return prefs.setString(key, value);
  }

  Future<bool> remove(String key) async {
    final prefs = await _getPreferences();
    return prefs.remove(key);
  }
}
