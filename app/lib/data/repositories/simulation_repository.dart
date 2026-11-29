import '../../models/simulation_status.dart';

abstract class SimulationRepository {
  Future<SimulationStatus> getStatus();
}
