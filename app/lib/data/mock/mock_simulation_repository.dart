import '../../models/simulation_status.dart';
import '../repositories/simulation_repository.dart';

class MockSimulationRepository implements SimulationRepository {
  @override
  Future<SimulationStatus> getStatus() async => SimulationStatus.initial();

  @override
  Future<SimulationStatus> start(String scenario, String intensity, {int total = 200}) async {
    return SimulationStatus.initial().copyWith(
      state: SimulationState.running,
      scenario: scenario,
      intensity: intensity,
      eventsTotal: total,
    );
  }

  @override
  Future<SimulationStatus> stop() async {
    return SimulationStatus.initial().copyWith(state: SimulationState.stopped);
  }
}