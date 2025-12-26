import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ThemeService {
  static const String _keyThemeMode = StorageKeys.themeMode;
  static const String _valueLight = 'light';
  static const String _valueDark = 'dark';
  static const String _valueSystem = 'system';

  // Get SharedPreferences instance
  Future<SharedPreferences?> get _prefs async {
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      return null;
    }
  }

  // Get current theme mode
  Future<String> getThemeMode() async {
    final prefs = await _prefs;
    if (prefs == null) return _valueSystem;
    return prefs.getString(_keyThemeMode) ?? _valueSystem;
  }

  // Set theme mode
  Future<void> setThemeMode(String mode) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setString(_keyThemeMode, mode);
  }

  // Check if dark mode is enabled
  Future<bool> isDarkMode() async {
    final mode = await getThemeMode();
    return mode == _valueDark;
  }

  // Check if light mode is enabled
  Future<bool> isLightMode() async {
    final mode = await getThemeMode();
    return mode == _valueLight;
  }

  // Check if system mode is enabled
  Future<bool> isSystemMode() async {
    final mode = await getThemeMode();
    return mode == _valueSystem;
  }
}
