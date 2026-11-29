enum ConnectionStateStatus {
  live,
  reconnecting,
  offline;

  static ConnectionStateStatus fromString(String? val) {
    return switch (val?.toLowerCase()) {
      'reconnecting' => ConnectionStateStatus.reconnecting,
      'offline' => ConnectionStateStatus.offline,
      _ => ConnectionStateStatus.live,
    };
  }

  String get label => switch (this) {
        ConnectionStateStatus.live => 'Live',
        ConnectionStateStatus.reconnecting => 'Reconnecting',
        ConnectionStateStatus.offline => 'Offline',
      };
}

class DashboardSummary {
  final int low;
  final int medium;
  final int high;
  final int critical;
  final int eventsProcessed;
  final ConnectionStateStatus connection;

  const DashboardSummary({
    required this.low,
    required this.medium,
    required this.high,
    required this.critical,
    required this.eventsProcessed,
    required this.connection,
  });

  int get totalIncidents => low + medium + high + critical;
  bool get isEmpty => totalIncidents == 0;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      low: json['low'] as int? ?? 0,
      medium: json['medium'] as int? ?? 0,
      high: json['high'] as int? ?? 0,
      critical: json['critical'] as int? ?? 0,
      eventsProcessed: json['events_processed'] as int? ?? 0,
      connection: ConnectionStateStatus.fromString(json['connection'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
        'low': low,
        'medium': medium,
        'high': high,
        'critical': critical,
        'events_processed': eventsProcessed,
        'connection': connection.label.toLowerCase(),
      };

  DashboardSummary copyWith({
    int? low,
    int? medium,
    int? high,
    int? critical,
    int? eventsProcessed,
    ConnectionStateStatus? connection,
  }) {
    return DashboardSummary(
      low: low ?? this.low,
      medium: medium ?? this.medium,
      high: high ?? this.high,
      critical: critical ?? this.critical,
      eventsProcessed: eventsProcessed ?? this.eventsProcessed,
      connection: connection ?? this.connection,
    );
  }
}
