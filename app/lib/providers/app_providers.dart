import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../app/api_config.dart';
import '../data/api/api_auth_repository.dart';
import '../data/api/api_client.dart';
import '../data/api/api_incident_repository.dart';
import '../data/api/api_settings_repository.dart';
import '../data/api/api_simulation_repository.dart';
import '../data/api/api_stats_repository.dart';
import '../data/mock/mock_config.dart';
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

final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  // The server says the saved login has expired: forget it and go back to sign-in.
  client.onUnauthorized = () {
    ref.read(authRepositoryProvider).clearSavedLogin();
    ref.read(currentUserProvider.notifier).setUser(null);
  };
  return client;
});

final incidentRepositoryProvider = Provider<IncidentRepository>((ref) {
  return ApiIncidentRepository(ref.read(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(ref.read(apiClientProvider));
});

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return ApiStatsRepository(ref.read(apiClientProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return ApiSettingsRepository(ref.read(apiClientProvider));
});

final simulationRepositoryProvider = Provider<SimulationRepository>((ref) {
  return ApiSimulationRepository(ref.read(apiClientProvider));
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
  String build() {
    final user = ref.watch(currentUserProvider); // reload after login / logout
    if (user != null) _load();
    return 'High';
  }

  /// Reads the real value from the backend so the screen shows the truth.
  Future<void> _load() async {
    try {
      final level = await ref.read(settingsRepositoryProvider).getServerAlertLevel();
      if (!ref.mounted) return;
      state = level;
      _enforceRule(level);
    } catch (_) {
      // keep the default; the screen still works
    }
  }

  /// Rule 10: a user's level cannot be lower than the server's.
  void _enforceRule(String level) {
    final userLevel = ref.read(userAlertLevelProvider);
    if (level == 'Critical' && userLevel == 'High and Critical') {
      ref.read(userAlertLevelProvider.notifier).setLevel('Critical only');
    }
  }

  Future<void> setLevel(String level) async {
    final previous = state;
    state = level;
    try {
      await ref.read(settingsRepositoryProvider).setServerAlertLevel(level);
      _enforceRule(level);
    } catch (_) {
      if (ref.mounted) state = previous; // the server refused (not admin, or unreachable)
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
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  Timer? _ping;
  int _attempt = 0;
  int _gen = 0; // changes on every rebuild, so stale callbacks can tell they are old

  @override
  LiveAlertsState build() {
    final user = ref.watch(currentUserProvider); // rebuild on login / logout
    final gen = ++_gen;
    ref.onDispose(() {
      _closeSocket();
      _retry?.cancel();
    });

    if (user != null) {
      _loadRecent(gen);
      _connect(gen);
    }

    return const LiveAlertsState(
      alerts: [],
      isPaused: false,
      connectionStatus: ConnectionStateStatus.reconnecting,
    );
  }

  bool _passes(Incident i, String level) {
    if (level == 'Critical only') return i.severity == Severity.critical;
    return i.severity == Severity.critical || i.severity == Severity.high;
  }

  /// The latest alerts already in the database, so the tab is not empty on open.
  Future<void> _loadRecent(int gen) async {
    try {
      final all = await ref.read(incidentRepositoryProvider).getIncidents();
      if (gen != _gen) return;
      final level = ref.read(userAlertLevelProvider);
      final recent = all.where((i) => _passes(i, level)).take(10).toList();
      final have = state.alerts.map((a) => a.id).toSet();
      state = state.copyWith(
        alerts: [...state.alerts, ...recent.where((r) => !have.contains(r.id))].take(30).toList(),
      );
    } catch (_) {
      // the list screens show their own errors; the live tab just stays empty
    }
  }

  Future<void> _connect(int gen) async {
    final token = ref.read(apiClientProvider).token;
    if (token == null || gen != _gen) return;
    try {
      final channel = WebSocketChannel.connect(
        Uri.parse('${ApiConfig.wsUrl}/ws/alerts?token=$token'),
      );
      await channel.ready;
      if (gen != _gen) {
        channel.sink.close();
        return;
      }
      _channel = channel;
      _attempt = 0;
      _setConnection(gen, ConnectionStateStatus.live);
      _ping = Timer.periodic(const Duration(seconds: 20), (_) {
        try {
          channel.sink.add('ping');
        } catch (_) {}
      });
      _sub = channel.stream.listen(
        (msg) => _onMessage(gen, msg),
        onDone: () => _scheduleRetry(gen),
        onError: (_) => _scheduleRetry(gen),
      );
    } catch (_) {
      _scheduleRetry(gen);
    }
  }

  void _onMessage(int gen, dynamic msg) {
    if (gen != _gen || state.isPaused) return;
    try {
      final data = json.decode(msg as String) as Map<String, dynamic>;
      if (data['type'] != 'incident') return;
      final incident = Incident.fromJson(data['incident'] as Map<String, dynamic>);
      if (!_passes(incident, ref.read(userAlertLevelProvider))) return;
      state = state.copyWith(alerts: [incident, ...state.alerts.take(29)]);
    } catch (_) {}
  }

  void _scheduleRetry(int gen) {
    if (gen != _gen) return;
    _closeSocket();
    _setConnection(gen, ConnectionStateStatus.reconnecting);
    final seconds = 1 << (_attempt > 4 ? 4 : _attempt); // 1, 2, 4, 8, 16
    _attempt++;
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), () => _connect(gen));
  }

  void _closeSocket() {
    _ping?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    _ping = null;
    _sub = null;
    _channel = null;
  }

  void _setConnection(int gen, ConnectionStateStatus status) {
    if (gen != _gen) return;
    state = state.copyWith(connectionStatus: status);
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
  Timer? _poll;

  @override
  SimulationStatus build() {
    final user = ref.watch(currentUserProvider); // reset on login / logout
    ref.onDispose(() => _poll?.cancel());
    if (user != null && user.isAdmin) _sync();
    return SimulationStatus.initial();
  }

  SimulationRepository get _repo => ref.read(simulationRepositoryProvider);

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  /// If a replay is already running on the server (or just finished), show it.
  Future<void> _sync() async {
    try {
      final s = await _repo.getStatus();
      if (!ref.mounted) return;
      if (s.state != SimulationState.idle) state = s;
      if (s.isRunning) _startPolling();
    } catch (_) {
      // the screen still works; Start will show the real error
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final s = await _repo.getStatus();
      if (!ref.mounted) return;
      state = s;
      if (!s.isRunning) _poll?.cancel();
    } catch (_) {
      // a missed poll is fine; the next one will catch up
    }
  }

  void setScenario(String scenario) {
    if (state.isRunning) return;
    state = state.copyWith(scenario: scenario);
  }

  void setIntensity(String intensity) {
    if (state.isRunning) return;
    state = state.copyWith(intensity: intensity);
  }

  Future<void> start() async {
    if (state.isRunning) return;
    state = state.copyWith(clearError: true);
    try {
      final s = await _repo.start(state.scenario, state.intensity);
      if (!ref.mounted) return;
      state = s;
      _startPolling();
    } catch (e) {
      if (ref.mounted) state = state.copyWith(error: _message(e));
    }
  }

  Future<void> stop() async {
    try {
      final s = await _repo.stop();
      _poll?.cancel();
      if (!ref.mounted) return;
      state = s;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(error: _message(e));
    }
  }

  void reset() {
    _poll?.cancel();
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