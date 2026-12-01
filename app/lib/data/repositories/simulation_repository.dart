import '../../models/simulation_status.dart';

abstract class SimulationRepository {
  Future<SimulationStatus> getStatus();

  /// Starts a replay on the server. [total] is how many events to send.
  Future<SimulationStatus> start(String scenario, String intensity, {int total = 200});

  Future<SimulationStatus> stop();
}
