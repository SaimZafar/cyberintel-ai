import 'package:shared_preferences/shared_preferences.dart';
import '../repositories/settings_repository.dart';

class MockSettingsRepository implements SettingsRepository {
  static const _keyUserAlertLevel = 'user_alert_level';
  static const _keyServerAlertLevel = 'server_alert_level';
  static const _keyDarkMode = 'dark_mode';
  static const _keyBiometric = 'biometric_enabled';

  @override
  Future<String> getUserAlertLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserAlertLevel) ?? 'High and Critical';
  }

  @override
  Future<void> setUserAlertLevel(String level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserAlertLevel, level);
  }

  @override
  Future<String> getServerAlertLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyServerAlertLevel) ?? 'High';
  }

  @override
  Future<void> setServerAlertLevel(String level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServerAlertLevel, level);
  }

  @override
  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDarkMode) ?? true;
  }

  @override
  Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkMode, isDark);
  }

  @override
  Future<bool> getBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBiometric) ?? true;
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometric, enabled);
  }
}
