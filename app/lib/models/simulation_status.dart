enum SimulationState {
  idle,
  running,
  stopped;

  static SimulationState fromString(String? val) {
    return switch (val?.toLowerCase()) {
      'running' => SimulationState.running,
      'stopped' => SimulationState.stopped,
      _ => SimulationState.idle,
    };
  }

  String get label => switch (this) {
        SimulationState.idle => 'Idle',
        SimulationState.running => 'Running',
        SimulationState.stopped => 'Stopped',
      };
}

class SimulationStatus {
  final SimulationState state;
  final String scenario;
  final String intensity;
  final int eventsSent;
  final int eventsTotal;
  final String? error;

  const SimulationStatus({
    required this.state,
    required this.scenario,
    required this.intensity,
    required this.eventsSent,
    required this.eventsTotal,
    this.error,
  });

  bool get isRunning => state == SimulationState.running;
  double get progress => eventsTotal > 0 ? (eventsSent / eventsTotal).clamp(0.0, 1.0) : 0.0;

  factory SimulationStatus.initial() => const SimulationStatus(
        state: SimulationState.idle,
        scenario: 'DoS',
        intensity: 'Medium',
        eventsSent: 0,
        eventsTotal: 500,
      );

  factory SimulationStatus.fromJson(Map<String, dynamic> j) {
    return SimulationStatus(
      state: SimulationState.fromString(j['state'] as String?),
      scenario: j['scenario'] as String? ?? 'DoS',
      intensity: j['intensity'] as String? ?? 'Medium',
      eventsSent: j['events_sent'] as int? ?? 0,
      eventsTotal: j['events_total'] as int? ?? 500,
      error: j['error'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'state': state.label.toLowerCase(),
        'scenario': scenario,
        'intensity': intensity,
        'events_sent': eventsSent,
        'events_total': eventsTotal,
      };

  SimulationStatus copyWith({
    SimulationState? state,
    String? scenario,
    String? intensity,
    int? eventsSent,
    int? eventsTotal,
    String? error,
    bool clearError = false,
  }) {
    return SimulationStatus(
      state: state ?? this.state,
      scenario: scenario ?? this.scenario,
      intensity: intensity ?? this.intensity,
      eventsSent: eventsSent ?? this.eventsSent,
      eventsTotal: eventsTotal ?? this.eventsTotal,
      error: clearError ? null : (error ?? this.error),
    );
  }
}