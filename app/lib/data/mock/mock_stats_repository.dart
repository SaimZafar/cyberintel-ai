import 'dart:convert';
import 'package:flutter/services.dart';
import '../../models/analytics.dart';
import '../../models/summary.dart';
import '../repositories/stats_repository.dart';
import 'mock_config.dart';

class MockStatsRepository implements StatsRepository {
  @override
  Future<DashboardSummary> getSummary() async {
    if (MockConfig.simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: MockConfig.simulatedDelayMs));
    }
    if (MockConfig.forceError) {
      throw Exception('Something went wrong. Check your connection and try again.');
    }
    if (MockConfig.forceEmpty) {
      return const DashboardSummary(
        low: 0,
        medium: 0,
        high: 0,
        critical: 0,
        eventsProcessed: 0,
        connection: ConnectionStateStatus.live,
      );
    }

    try {
      final jsonString = await rootBundle.loadString('assets/mock/summary.json');
      final Map<String, dynamic> data = json.decode(jsonString) as Map<String, dynamic>;
      var summary = DashboardSummary.fromJson(data);
      if (MockConfig.forceOffline) {
        summary = summary.copyWith(connection: ConnectionStateStatus.offline);
      }
      return summary;
    } catch (_) {
      return const DashboardSummary(
        low: 12,
        medium: 8,
        high: 5,
        critical: 3,
        eventsProcessed: 1240,
        connection: ConnectionStateStatus.live,
      );
    }
  }

  @override
  Future<AnalyticsData> getAnalytics() async {
    if (MockConfig.simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: MockConfig.simulatedDelayMs));
    }
    if (MockConfig.forceError) {
      throw Exception('Something went wrong. Check your connection and try again.');
    }
    if (MockConfig.forceEmpty) {
      return const AnalyticsData(datasets: {});
    }

    try {
      final jsonString = await rootBundle.loadString('assets/mock/analytics.json');
      final Map<String, dynamic> data = json.decode(jsonString) as Map<String, dynamic>;
      return AnalyticsData.fromJson(data);
    } catch (_) {
      return const AnalyticsData(datasets: {});
    }
  }
}
