import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class SettingsService {
  static const String _keyNotifications = StorageKeys.allowNotifications;
  static const String _keyLocation = StorageKeys.allowLocation;
  static const String _keyCamera = StorageKeys.allowCamera;
  static const String _keyStorage = StorageKeys.allowStorage;
  static const String _keyMicrophone = StorageKeys.allowMicrophone;
  static const String _keyBiometric = StorageKeys.allowBiometric;

  // Get SharedPreferences instance
  Future<SharedPreferences?> get _prefs async {
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      // Handle web platform issues - might need full restart
      return null;
    }
  }

  // Notifications
  Future<bool> getAllowNotifications() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyNotifications) ?? false;
  }

  Future<void> setAllowNotifications(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyNotifications, value);
  }

  // Location
  Future<bool> getAllowLocation() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyLocation) ?? false;
  }

  Future<void> setAllowLocation(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyLocation, value);
  }

  // Camera
  Future<bool> getAllowCamera() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyCamera) ?? false;
  }

  Future<void> setAllowCamera(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyCamera, value);
  }

  // Storage
  Future<bool> getAllowStorage() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyStorage) ?? false;
  }

  Future<void> setAllowStorage(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyStorage, value);
  }

  // Microphone
  Future<bool> getAllowMicrophone() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyMicrophone) ?? false;
  }

  Future<void> setAllowMicrophone(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyMicrophone, value);
  }

  // Biometric
  Future<bool> getAllowBiometric() async {
    final prefs = await _prefs;
    if (prefs == null) return false;
    return prefs.getBool(_keyBiometric) ?? false;
  }

  Future<void> setAllowBiometric(bool value) async {
    final prefs = await _prefs;
    if (prefs == null) return;
    await prefs.setBool(_keyBiometric, value);
  }
}
