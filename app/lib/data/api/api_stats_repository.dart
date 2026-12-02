import '../../models/analytics.dart';
import '../../models/summary.dart';
import '../repositories/stats_repository.dart';
import 'api_client.dart';

/// Dashboard counts and analytics charts from the backend.
class ApiStatsRepository implements StatsRepository {
  ApiStatsRepository(this._api);
  final ApiClient _api;

  @override
  Future<DashboardSummary> getSummary() async {
    try {
      final res = await _api.dio.get('/stats/summary');
      return DashboardSummary.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<AnalyticsData> getAnalytics() async {
    try {
      // Tell the server our UTC offset so the chart labels match the phone's clock.
      final res = await _api.dio.get('/stats/analytics',
          queryParameters: {'tz_offset': DateTime.now().timeZoneOffset.inMinutes});
      return AnalyticsData.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }
}