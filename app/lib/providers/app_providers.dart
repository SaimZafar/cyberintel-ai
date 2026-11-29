import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mock/mock_auth_repository.dart';
import '../data/mock/mock_config.dart';
import '../data/mock/mock_incident_repository.dart';
import '../data/mock/mock_settings_repository.dart';
import '../data/mock/mock_simulation_repository.dart';
import '../data/mock/mock_stats_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/incident_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/simulation_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../models/analytics.dart';
import '../models/incident.dart';
import '../models/simulation_status.dart';
import '../models/summary.dart';
import '../models/user.dart';
import 'incident_filters.dart';

// --- Repositories ---

final incidentRepositoryProvider = Provider<IncidentRepository>((ref) {
  return MockIncidentRepository();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository();
});

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return MockStatsRepository();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return MockSettingsRepository();
});

final simulationRepositoryProvider = Provider<SimulationRepository>((ref) {
  return MockSimulationRepository();
});

// --- User & Auth ---

class CurrentUserNotifier extends Notifier<User?> {
  @override
  User? build() => null;

  void setUser(User? user) => state = user;
}

final currentUserProvider = NotifierProvider<CurrentUserNotifier, User?>(() {
  return CurrentUserNotifier();
});

// --- Theme Mode ---

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _loadInitial();
    return ThemeMode.dark; // Default dark console theme
  }

  Future<void> _loadInitial() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isDark = await settingsRepo.getDarkMode();
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggleTheme() async {
    final newMode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = newMode;
    final settingsRepo = ref.read(settingsRepositoryProvider);
    await settingsRepo.setDarkMode(newMode == ThemeMode.dark);
  }

  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    final settingsRepo = ref.read(settingsRepositoryProvider);
    await settingsRepo.setDarkMode(mode == ThemeMode.dark);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});

// --- Alert Levels ---

class ServerAlertLevelNotifier extends Notifier<String> {
  @override
  String build() => 'High';

  Future<void> setLevel(String level) async {
    state = level;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.setServerAlertLevel(level);

    // Enforce Rule 10: user level cannot be lower than server level
    final userLevel = ref.read(userAlertLevelProvider);
    if (level == 'Critical' && userLevel == 'High and Critical') {
      ref.read(userAlertLevelProvider.notifier).setLevel('Critical only');
    }
  }
}

final serverAlertLevelProvider = NotifierProvider<ServerAlertLevelNotifier, String>(() {
  return ServerAlertLevelNotifier();
});

class UserAlertLevelNotifier extends Notifier<String> {
  @override
  String build() => 'High and Critical';

  Future<void> setLevel(String level) async {
    final serverLevel = ref.read(serverAlertLevelProvider);
    // User cannot set lower alert level than server level
    if (serverLevel == 'Critical' && level == 'High and Critical') {
      state = 'Critical only';
      return;
    }
    state = level;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.setUserAlertLevel(level);
  }
}

final userAlertLevelProvider = NotifierProvider<UserAlertLevelNotifier, String>(() {
  return UserAlertLevelNotifier();
});

// --- Incident Filters ---

class IncidentFiltersNotifier extends Notifier<IncidentFilters> {
  @override
  IncidentFilters build() => const IncidentFilters();

  void update(IncidentFilters filters) => state = filters;

  void setSeverity(String severity) => state = state.copyWith(severity: severity);

  void setStatus(String status) => state = state.copyWith(status: status);

  void setCategory(String category) => state = state.copyWith(category: category);

  void setQuery(String query) => state = state.copyWith(query: query);

  void clear() => state = const IncidentFilters();
}

final incidentFiltersProvider =
    NotifierProvider<IncidentFiltersNotifier, IncidentFilters>(() {
  return IncidentFiltersNotifier();
});

// --- Incident List & Detail Providers ---

final incidentListProvider = FutureProvider<List<Incident>>((ref) async {
  final repo = ref.watch(incidentRepositoryProvider);
  final filters = ref.watch(incidentFiltersProvider);

  return repo.getIncidents(
    severity: filters.severity,
    category: filters.category,
    status: filters.status,
    query: filters.query,
  );
});

final incidentDetailProvider =
    FutureProvider.family<Incident, int>((ref, id) async {
  final repo = ref.watch(incidentRepositoryProvider);
  return repo.getIncident(id);
});

// --- Summary & Analytics ---

final summaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final repo = ref.watch(statsRepositoryProvider);
  return repo.getSummary();
});

final analyticsRangeProvider = NotifierProvider<AnalyticsRangeNotifier, String>(() {
  return AnalyticsRangeNotifier();
});

class AnalyticsRangeNotifier extends Notifier<String> {
  @override
  String build() => 'today';

  void setRange(String range) => state = range;
}

final analyticsProvider = FutureProvider<AnalyticsData>((ref) async {
  final repo = ref.watch(statsRepositoryProvider);
  return repo.getAnalytics();
});

// --- Connection Status ---

class ConnectionStatusNotifier extends Notifier<ConnectionStateStatus> {
  @override
  ConnectionStateStatus build() => ConnectionStateStatus.live;

  void setStatus(ConnectionStateStatus status) => state = status;
}

final connectionStatusProvider =
    NotifierProvider<ConnectionStatusNotifier, ConnectionStateStatus>(() {
  return ConnectionStatusNotifier();
});

// --- Live Alerts Provider ---

class LiveAlertsState {
  final List<Incident> alerts;
  final bool isPaused;
  final ConnectionStateStatus connectionStatus;

  const LiveAlertsState({
    required this.alerts,
    required this.isPaused,
    required this.connectionStatus,
  });

  LiveAlertsState copyWith({
    List<Incident>? alerts,
    bool? isPaused,
    ConnectionStateStatus? connectionStatus,
  }) {
    return LiveAlertsState(
      alerts: alerts ?? this.alerts,
      isPaused: isPaused ?? this.isPaused,
      connectionStatus: connectionStatus ?? this.connectionStatus,
    );
  }
}

class LiveAlertsNotifier extends Notifier<LiveAlertsState> {
  Timer? _timer;
  int _streamIndex = 0;
  List<Incident> _pool = [];

  @override
  LiveAlertsState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });

    _initialize();

    return const LiveAlertsState(
      alerts: [],
      isPaused: false,
      connectionStatus: ConnectionStateStatus.live,
    );
  }

  Future<void> _initialize() async {
    final repo = ref.read(incidentRepositoryProvider);
    final all = await repo.getIncidents();
    _pool = List<Incident>.from(all);

    // Initial population with items matching filter
    final userLevel = ref.read(userAlertLevelProvider);
    final filtered = _filterByAlertLevel(_pool.take(5).toList(), userLevel);
    state = state.copyWith(alerts: filtered);

    _startTimer();
  }

  List<Incident> _filterByAlertLevel(List<Incident> items, String level) {
    if (level == 'Critical only') {
      return items.where((i) => i.severity == Severity.critical).toList();
    }
    return items
        .where((i) => i.severity == Severity.critical || i.severity == Severity.high)
        .toList();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (state.isPaused || _pool.isEmpty) return;

      _streamIndex = (_streamIndex + 1) % _pool.length;
      final template = _pool[_streamIndex];

      // Create a fresh mock live alert
      final liveIncident = template.copyWith(
        id: 200 + DateTime.now().millisecondsSinceEpoch % 800,
        createdAt: DateTime.now(),
        status: IncidentStatus.newIncident,
      );

      final userLevel = ref.read(userAlertLevelProvider);
      final passesFilter = (userLevel == 'Critical only')
          ? liveIncident.severity == Severity.critical
          : (liveIncident.severity == Severity.critical ||
              liveIncident.severity == Severity.high);

      if (passesFilter) {
        state = state.copyWith(
          alerts: [liveIncident, ...state.alerts.take(29)],
        );
      }
    });
  }

  void togglePause() {
    state = state.copyWith(isPaused: !state.isPaused);
  }

  void pushIncident(Incident incident) {
    state = state.copyWith(
      alerts: [incident, ...state.alerts.take(29)],
    );
  }

  void updateConnection(ConnectionStateStatus status) {
    state = state.copyWith(connectionStatus: status);
  }
}

final liveAlertsProvider =
    NotifierProvider<LiveAlertsNotifier, LiveAlertsState>(() {
  return LiveAlertsNotifier();
});

// --- Simulation Lab Provider ---

class SimulationNotifier extends Notifier<SimulationStatus> {
  Timer? _tickTimer;

  @override
  SimulationStatus build() {
    ref.onDispose(() {
      _tickTimer?.cancel();
    });
    return SimulationStatus.initial();
  }

  void setScenario(String scenario) {
    if (state.isRunning) return;
    state = state.copyWith(scenario: scenario);
  }

  void setIntensity(String intensity) {
    if (state.isRunning) return;
    state = state.copyWith(intensity: intensity);
  }

  void start() {
    if (state.isRunning) return;

    state = state.copyWith(
      state: SimulationState.running,
      eventsSent: 0,
    );

    // Rates: Low = 2 per sec (1 every 500ms), Medium = 5 per sec (1 every 200ms), High = 10 per sec (1 every 100ms)
    final intervalMs = switch (state.intensity.toLowerCase()) {
      'low' => 500,
      'high' => 100,
      _ => 200, // medium
    };

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      final currentSent = state.eventsSent + 1;
      if (currentSent >= state.eventsTotal) {
        timer.cancel();
        state = state.copyWith(
          eventsSent: state.eventsTotal,
          state: SimulationState.stopped,
        );
      } else {
        state = state.copyWith(eventsSent: currentSent);
      }
    });
  }

  void stop() {
    _tickTimer?.cancel();
    state = state.copyWith(state: SimulationState.stopped);
  }

  void reset() {
    _tickTimer?.cancel();
    state = SimulationStatus.initial();
  }
}

final simulationProvider =
    NotifierProvider<SimulationNotifier, SimulationStatus>(() {
  return SimulationNotifier();
});

// --- Demo Tools & Test Config State ---

class DemoToolsState {
  final bool forceOffline;
  final bool forceError;
  final bool forceEmpty;

  const DemoToolsState({
    required this.forceOffline,
    required this.forceError,
    required this.forceEmpty,
  });
}

class DemoToolsNotifier extends Notifier<DemoToolsState> {
  @override
  DemoToolsState build() => DemoToolsState(
        forceOffline: MockConfig.forceOffline,
        forceError: MockConfig.forceError,
        forceEmpty: MockConfig.forceEmpty,
      );

  void toggleOffline(bool val) {
    MockConfig.forceOffline = val;
    state = DemoToolsState(
      forceOffline: val,
      forceError: state.forceError,
      forceEmpty: state.forceEmpty,
    );
    ref.invalidate(summaryProvider);
  }

  void toggleError(bool val) {
    MockConfig.forceError = val;
    state = DemoToolsState(
      forceOffline: state.forceOffline,
      forceError: val,
      forceEmpty: state.forceEmpty,
    );
    ref.invalidate(incidentListProvider);
    ref.invalidate(summaryProvider);
    ref.invalidate(analyticsProvider);
  }

  void toggleEmpty(bool val) {
    MockConfig.forceEmpty = val;
    state = DemoToolsState(
      forceOffline: state.forceOffline,
      forceError: state.forceError,
      forceEmpty: val,
    );
    ref.invalidate(incidentListProvider);
    ref.invalidate(summaryProvider);
    ref.invalidate(analyticsProvider);
  }
}

final demoToolsProvider = NotifierProvider<DemoToolsNotifier, DemoToolsState>(() {
  return DemoToolsNotifier();
});
