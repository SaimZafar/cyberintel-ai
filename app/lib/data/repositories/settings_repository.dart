abstract class SettingsRepository {
  Future<String> getUserAlertLevel();
  Future<void> setUserAlertLevel(String level);
  Future<String> getServerAlertLevel();
  Future<void> setServerAlertLevel(String level);
  Future<bool> getDarkMode();
  Future<void> setDarkMode(bool isDark);
  Future<bool> getBiometricEnabled();
  Future<void> setBiometricEnabled(bool enabled);
}
