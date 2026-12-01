/// Where the backend lives. Set it when you run or build, no code edit needed:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:9000
/// Default is the Android emulator's address for the laptop.
class ApiConfig {
  static const baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:9000');

  static String get wsUrl =>
      baseUrl.replaceFirst('http://', 'ws://').replaceFirst('https://', 'wss://');
}