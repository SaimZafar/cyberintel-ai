import '../mock/mock_settings_repository.dart';
import 'api_client.dart';

/// Phone-local settings (theme, biometric, your own alert level) come from the parent class.
/// The server alert level is the backend's setting, so it is read and written over the API.
class ApiSettingsRepository extends MockSettingsRepository {
  ApiSettingsRepository(this._api);
  final ApiClient _api;

  @override
  Future<String> getServerAlertLevel() async {
    try {
      final res = await _api.dio.get('/settings/server-alert-level');
      return (res.data as Map<String, dynamic>)['level'] as String;
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<void> setServerAlertLevel(String level) async {
    try {
      await _api.dio.put('/settings/server-alert-level', data: {'level': level});
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }
}