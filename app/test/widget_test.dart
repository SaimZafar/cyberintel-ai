import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cyberintel_ai/app/theme.dart';
import 'package:cyberintel_ai/models/incident.dart';
import 'package:cyberintel_ai/models/user.dart';
import 'package:cyberintel_ai/providers/app_providers.dart';
import 'package:cyberintel_ai/screens/incident_detail_screen.dart';
import 'package:cyberintel_ai/screens/login_screen.dart';
import 'package:cyberintel_ai/screens/settings_screen.dart';

class FakeCurrentUserNotifier extends CurrentUserNotifier {
  final User? _user;
  FakeCurrentUserNotifier(this._user);

  @override
  User? build() => _user;
}

void main() {
  group('CyberIntel AI Core Acceptance Tests', () {
    // Test 1: Uncertainty hedge rule displayTitle
    test('1. displayTitle getter returns family attack when confident is false', () {
      final incidentUncertain = Incident(
        id: 107,
        sourceId: 'srv-db-03',
        attackCategory: 'Backdoor',
        family: 'Exploit-type',
        confident: false,
        confidence: 0.62,
        anomalyScore: 0.81,
        severityScore: 78.0,
        severity: Severity.high,
        status: IncidentStatus.newIncident,
        createdAt: DateTime.now(),
        severityBreakdown: const SeverityBreakdown(
          confidence: 0.62,
          anomaly: 0.81,
          categoryWeight: 0.85,
        ),
      );

      final incidentConfident = incidentUncertain.copyWith(
        confident: true,
      );

      expect(incidentUncertain.displayTitle, 'Exploit-type attack');
      expect(incidentConfident.displayTitle, 'Backdoor');
    });

    // Test 2: Login validation
    testWidgets('2. Login form shows validation errors on empty submission', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      final loginButton = find.widgetWithText(ElevatedButton, 'Login to Console');
      expect(loginButton, findsOneWidget);

      // Tap login without typing anything
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);

      // Enter valid email and short password
      await tester.enterText(find.byType(TextFormField).first, 'analyst@cyberintel.test');
      await tester.enterText(find.byType(TextFormField).last, '123');
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text('Email is required'), findsNothing);
      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    });

    // Test 3: Incident Detail uncertainty note
    testWidgets('3. Incident detail shows uncertainty note only when confident is false',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockUncertainIncident = Incident(
        id: 107,
        sourceId: 'srv-db-03',
        attackCategory: 'Backdoor',
        family: 'Exploit-type',
        confident: false,
        confidence: 0.62,
        anomalyScore: 0.81,
        severityScore: 78.0,
        severity: Severity.high,
        status: IncidentStatus.newIncident,
        createdAt: DateTime.now(),
        severityBreakdown: const SeverityBreakdown(
          confidence: 0.62,
          anomaly: 0.81,
          categoryWeight: 0.85,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            incidentDetailProvider(107).overrideWith((ref) => mockUncertainIncident),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const IncidentDetailScreen(incidentId: 107),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Uncertain Classification'), findsOneWidget);
      expect(
        find.textContaining('The specific attack type is uncertain.'),
        findsOneWidget,
      );
    });

    // Test 4a: Analyst role hiding
    testWidgets('4a. Analyst does NOT see Simulation Lab or Server Alert Level', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const analystUser = User(
        id: 1,
        name: 'Analyst Alex',
        email: 'analyst@cyberintel.test',
        role: UserRole.analyst,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith(() => FakeCurrentUserNotifier(analystUser)),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Simulation Lab'), findsNothing);
      expect(find.text('Server Alert Enforcement Level'), findsNothing);
    });

    // Test 4b: Admin role visibility
    testWidgets('4b. Admin DOES see Simulation Lab tile and Server Alert Level', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const adminUser = User(
        id: 2,
        name: 'Admin Sarah',
        email: 'admin@cyberintel.test',
        role: UserRole.admin,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith(() => FakeCurrentUserNotifier(adminUser)),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const SettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Scroll to make sure it is in view if needed
      await tester.scrollUntilVisible(find.text('Simulation Lab'), 100.0);
      expect(find.text('Simulation Lab'), findsOneWidget);
      expect(find.text('Server Alert Enforcement Level'), findsOneWidget);
    });

    // Test 5: Incident List severity filtering
    test('5. Severity filtering correctly filters incidents', () {
      final list = [
        Incident(
          id: 1,
          sourceId: 'host-1',
          attackCategory: 'DoS',
          confident: true,
          confidence: 0.9,
          anomalyScore: 0.8,
          severityScore: 88,
          severity: Severity.critical,
          status: IncidentStatus.newIncident,
          createdAt: DateTime.now(),
          severityBreakdown: const SeverityBreakdown(confidence: 0.9, anomaly: 0.8, categoryWeight: 0.9),
        ),
        Incident(
          id: 2,
          sourceId: 'host-2',
          attackCategory: 'Exploits',
          confident: true,
          confidence: 0.8,
          anomalyScore: 0.7,
          severityScore: 72,
          severity: Severity.high,
          status: IncidentStatus.newIncident,
          createdAt: DateTime.now(),
          severityBreakdown: const SeverityBreakdown(confidence: 0.8, anomaly: 0.7, categoryWeight: 0.8),
        ),
      ];

      final filtered = list.where((i) => i.severity == Severity.critical).toList();
      expect(filtered.length, 1);
      expect(filtered.first.attackCategory, 'DoS');
    });
  });
}
