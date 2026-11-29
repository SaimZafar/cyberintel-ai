class OverTimePoint {
  final String label;
  final int count;

  const OverTimePoint({required this.label, required this.count});

  factory OverTimePoint.fromJson(Map<String, dynamic> j) => OverTimePoint(
        label: j['label'] as String? ?? '',
        count: j['count'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {'label': label, 'count': count};
}

class ServicePoint {
  final String service;
  final int count;

  const ServicePoint({required this.service, required this.count});

  factory ServicePoint.fromJson(Map<String, dynamic> j) => ServicePoint(
        service: j['service'] as String? ?? '',
        count: j['count'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {'service': service, 'count': count};
}

class AnalyticsDataset {
  final Map<String, int> byCategory;
  final List<OverTimePoint> overTime;
  final Map<String, int> bySeverity;
  final List<ServicePoint> topServices;

  const AnalyticsDataset({
    required this.byCategory,
    required this.overTime,
    required this.bySeverity,
    required this.topServices,
  });

  bool get isEmpty =>
      byCategory.isEmpty && overTime.isEmpty && bySeverity.isEmpty && topServices.isEmpty;

  factory AnalyticsDataset.fromJson(Map<String, dynamic> j) {
    return AnalyticsDataset(
      byCategory: (j['by_category'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          {},
      overTime: (j['over_time'] as List<dynamic>?)
              ?.map((e) => OverTimePoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      bySeverity: (j['by_severity'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ) ??
          {},
      topServices: (j['top_services'] as List<dynamic>?)
              ?.map((e) => ServicePoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'by_category': byCategory,
        'over_time': overTime.map((p) => p.toJson()).toList(),
        'by_severity': bySeverity,
        'top_services': topServices.map((p) => p.toJson()).toList(),
      };
}

class AnalyticsData {
  final Map<String, AnalyticsDataset> datasets;

  const AnalyticsData({required this.datasets});

  AnalyticsDataset getForRange(String range) {
    return datasets[range] ??
        datasets['today'] ??
        const AnalyticsDataset(
          byCategory: {},
          overTime: [],
          bySeverity: {},
          topServices: [],
        );
  }

  factory AnalyticsData.fromJson(Map<String, dynamic> j) {
    final Map<String, AnalyticsDataset> map = {};
    j.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        map[key] = AnalyticsDataset.fromJson(value);
      }
    });
    return AnalyticsData(datasets: map);
  }
}
