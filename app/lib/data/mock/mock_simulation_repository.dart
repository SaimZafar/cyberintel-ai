import '../../models/simulation_status.dart';
import '../repositories/simulation_repository.dart';

class MockSimulationRepository implements SimulationRepository {
  @override
  Future<SimulationStatus> getStatus() async {
    return SimulationStatus.initial();
  }
}
