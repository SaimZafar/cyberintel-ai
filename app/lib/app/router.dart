import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/user.dart';
import '../providers/app_providers.dart';
import '../screens/analytics_screen.dart';
import '../screens/biometric_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/incident_detail_screen.dart';
import '../screens/incident_list_screen.dart';
import '../screens/live_alerts_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/settings_screen.dart';
import '../screens/simulation_lab_screen.dart';
import '../screens/splash_screen.dart';
import '../services/biometric_service.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'rootNav');

  // Re-run the redirect whenever the user logs in or out (including when a session expires).
  final refresh = ValueNotifier<int>(0);
  ref.listen(currentUserProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    refreshListenable: refresh,
    initialLocation: '/splash',
    redirect: (context, state) {
      final user = ref.read(currentUserProvider);
      final loc = state.matchedLocation;

      final isAuthFlow = loc == '/login' || loc == '/splash' || loc == '/biometric';

      // If not logged in and trying to access app screens, go to login
      if (user == null && !isAuthFlow) {
        return '/login';
      }

      // Role check: If not admin and trying to access simulation lab, bounce to dashboard
      if (loc == '/simulation' && user?.role != UserRole.admin) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/biometric',
        builder: (context, state) =>
            BiometricScreen(returnTo: state.uri.queryParameters['from']),
      ),

      // StatefulShellRoute for Bottom Navigation (Preserves Tab State)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/incidents',
                builder: (context, state) => const IncidentListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/alerts',
                builder: (context, state) => const LiveAlertsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Detail Route (Works from cold start with just an id)
      GoRoute(
        path: '/incident/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final idStr = state.pathParameters['id'] ?? '0';
          final id = int.tryParse(idStr) ?? 0;
          return IncidentDetailScreen(incidentId: id);
        },
      ),

      // Simulation Lab (Admin Only)
      GoRoute(
        path: '/simulation',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SimulationLabScreen(),
      ),
    ],
  );

  // Lock the app again when it comes back after being away for a while.
  final lockObserver = _AppLockObserver(ref, router);
  WidgetsBinding.instance.addObserver(lockObserver);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(lockObserver));

  return router;
});

/// Asks for the fingerprint again when the app returns from the background
/// after [_lockAfter]. A quick app switch does not lock it.
class _AppLockObserver with WidgetsBindingObserver {
  _AppLockObserver(this._ref, this._router);

  final Ref _ref;
  final GoRouter _router;
  DateTime? _leftAt;

  static const _lockAfter = Duration(seconds: 30);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null && DateTime.now().difference(left) >= _lockAfter) {
        _lock();
      }
    }
  }

  Future<void> _lock() async {
    if (_ref.read(currentUserProvider) == null) return; // nobody is logged in
    final bio = _ref.read(biometricServiceProvider);
    if (!(await bio.isEnabled() && await bio.isAvailable())) return;

    final here = _router.routerDelegate.currentConfiguration.uri.toString();
    if (here.startsWith('/biometric') ||
        here.startsWith('/login') ||
        here.startsWith('/splash')) {
      return;
    }
    _router.go('/biometric?from=${Uri.encodeComponent(here)}');
  }
}