import '../../models/simulation_status.dart';
import '../repositories/simulation_repository.dart';
import 'api_client.dart';

/// The Simulation Lab on the backend (admin only): replays recorded events through the detector.
class ApiSimulationRepository implements SimulationRepository {
  ApiSimulationRepository(this._api);
  final ApiClient _api;

  SimulationStatus _parse(dynamic data) =>
      SimulationStatus.fromJson(data as Map<String, dynamic>);

  @override
  Future<SimulationStatus> getStatus() async {
    try {
      final res = await _api.dio.get('/simulation/status');
      return _parse(res.data);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<SimulationStatus> start(String scenario, String intensity, {int total = 200}) async {
    try {
      final res = await _api.dio.post('/simulation/start',
          data: {'scenario': scenario, 'intensity': intensity, 'total': total});
      return _parse(res.data);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<SimulationStatus> stop() async {
    try {
      final res = await _api.dio.post('/simulation/stop');
      return _parse(res.data);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }
}