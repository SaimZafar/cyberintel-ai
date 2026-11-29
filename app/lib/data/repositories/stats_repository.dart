import '../../models/analytics.dart';
import '../../models/summary.dart';

abstract class StatsRepository {
  Future<DashboardSummary> getSummary();
  Future<AnalyticsData> getAnalytics();
}
