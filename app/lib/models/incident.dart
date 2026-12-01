import 'package:flutter/material.dart';
import 'note.dart';

enum Severity {
  low,
  medium,
  high,
  critical;

  String get label => switch (this) {
        Severity.critical => 'Critical',
        Severity.high => 'High',
        Severity.medium => 'Medium',
        Severity.low => 'Low',
      };

  IconData get icon => switch (this) {
        Severity.critical => Icons.error,
        Severity.high => Icons.warning_amber,
        Severity.medium => Icons.info_outline,
        Severity.low => Icons.check_circle_outline,
      };
}

Severity severityFrom(String? s) => switch (s?.toLowerCase()) {
      'critical' => Severity.critical,
      'high' => Severity.high,
      'medium' => Severity.medium,
      _ => Severity.low,
    };

enum IncidentStatus {
  newIncident,
  confirmed,
  falseAlarm,
  resolved;

  String get label => switch (this) {
        IncidentStatus.newIncident => 'New',
        IncidentStatus.confirmed => 'Confirmed',
        IncidentStatus.falseAlarm => 'False Alarm',
        IncidentStatus.resolved => 'Resolved',
      };
}

IncidentStatus statusFrom(String? s) => switch (s?.toLowerCase()) {
      'confirmed' => IncidentStatus.confirmed,
      'false alarm' || 'falsealarm' => IncidentStatus.falseAlarm,
      'resolved' => IncidentStatus.resolved,
      _ => IncidentStatus.newIncident,
    };

class SeverityBreakdown {
  final double confidence;
  final double anomaly;
  final double categoryWeight;

  const SeverityBreakdown({
    required this.confidence,
    required this.anomaly,
    required this.categoryWeight,
  });

  factory SeverityBreakdown.fromJson(Map<String, dynamic>? j) {
    if (j == null) {
      return const SeverityBreakdown(confidence: 0, anomaly: 0, categoryWeight: 0);
    }
    return SeverityBreakdown(
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0.0,
      anomaly: (j['anomaly'] as num?)?.toDouble() ?? 0.0,
      categoryWeight: (j['category_weight'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'confidence': confidence,
        'anomaly': anomaly,
        'category_weight': categoryWeight,
      };
}

class TopFeature {
  final String name;
  final Object value;
  final double contribution;
  final String direction; // 'supports' or 'argues against'
  final String text;

  const TopFeature({
    required this.name,
    required this.value,
    required this.contribution,
    required this.direction,
    required this.text,
  });

  bool get supports => direction.toLowerCase() == 'supports';

  factory TopFeature.fromJson(Map<String, dynamic> j) => TopFeature(
        name: j['name'] as String? ?? '',
        value: j['value'] ?? '',
        contribution: (j['contribution'] as num?)?.toDouble() ?? 0.0,
        direction: j['direction'] as String? ?? 'supports',
        text: j['text'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'value': value,
        'contribution': contribution,
        'direction': direction,
        'text': text,
      };
}

class Incident {
  final int id;
  final String sourceId;
  final String attackCategory;
  final String? family;
  final bool confident;
  final double confidence;
  final double anomalyScore;
  final double severityScore;
  final Severity severity;
  final IncidentStatus status;
  final DateTime createdAt;
  final SeverityBreakdown severityBreakdown;
  final List<TopFeature> topFeatures;
  final String explanationText;
  final List<String> suggestedSteps;
  final String explanationSource;
  final String modelVersion;
  final List<Note> notes;

  const Incident({
    required this.id,
    required this.sourceId,
    required this.attackCategory,
    this.family,
    required this.confident,
    required this.confidence,
    required this.anomalyScore,
    required this.severityScore,
    required this.severity,
    required this.status,
    required this.createdAt,
    required this.severityBreakdown,
    this.topFeatures = const [],
    this.explanationText = '',
    this.suggestedSteps = const [],
    this.explanationSource = 'template',
    this.modelVersion = 'v1',
    this.notes = const [],
  });

  /// The title shown to the user. Rule 10.1 of Part 1: never show an uncertain name as a fact.
  String get displayTitle =>
      confident || family == null || family!.isEmpty ? attackCategory : '$family attack';

  factory Incident.fromJson(Map<String, dynamic> j) {
    final rawSeverity = j['severity_level'] as String? ?? 'Low';
    final rawStatus = j['status'] as String? ?? 'New';

    return Incident(
      id: j['id'] as int? ?? 0,
      sourceId: j['source_id'] as String? ?? 'unknown',
      attackCategory: j['attack_category'] as String? ?? 'Generic',
      family: j['attack_family'] as String?,
      confident: j['name_is_confident'] as bool? ?? true,
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0.5,
      anomalyScore: (j['anomaly_score'] as num?)?.toDouble() ?? 0.5,
      severityScore: (j['severity_score'] as num?)?.toDouble() ?? 50.0,
      severity: severityFrom(rawSeverity),
      status: statusFrom(rawStatus),
      createdAt: j['created_at'] != null
          ? DateTime.tryParse(j['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      severityBreakdown: SeverityBreakdown.fromJson(
        j['severity_breakdown'] as Map<String, dynamic>?,
      ),
      topFeatures: (j['top_features'] as List<dynamic>?)
              ?.map((e) => TopFeature.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      explanationText: j['explanation_text'] as String? ?? '',
      suggestedSteps: (j['suggested_steps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      explanationSource: j['explanation_source'] as String? ?? 'template',
      modelVersion: j['model_version'] as String? ?? 'v1',
      notes: (j['notes'] as List<dynamic>?)
              ?.map((e) => Note.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source_id': sourceId,
        'attack_category': attackCategory,
        'attack_family': family,
        'name_is_confident': confident,
        'confidence': confidence,
        'anomaly_score': anomalyScore,
        'severity_score': severityScore,
        'severity_level': severity.label,
        'status': status.label,
        'created_at': createdAt.toIso8601String(),
        'severity_breakdown': severityBreakdown.toJson(),
        'top_features': topFeatures.map((f) => f.toJson()).toList(),
        'explanation_text': explanationText,
        'suggested_steps': suggestedSteps,
        'explanation_source': explanationSource,
        'model_version': modelVersion,
        'notes': notes.map((n) => n.toJson()).toList(),
      };

  Incident copyWith({
    int? id,
    String? sourceId,
    String? attackCategory,
    String? family,
    bool? confident,
    double? confidence,
    double? anomalyScore,
    double? severityScore,
    Severity? severity,
    IncidentStatus? status,
    DateTime? createdAt,
    SeverityBreakdown? severityBreakdown,
    List<TopFeature>? topFeatures,
    String? explanationText,
    List<String>? suggestedSteps,
    String? explanationSource,
    String? modelVersion,
    List<Note>? notes,
  }) {
    return Incident(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      attackCategory: attackCategory ?? this.attackCategory,
      family: family ?? this.family,
      confident: confident ?? this.confident,
      confidence: confidence ?? this.confidence,
      anomalyScore: anomalyScore ?? this.anomalyScore,
      severityScore: severityScore ?? this.severityScore,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      severityBreakdown: severityBreakdown ?? this.severityBreakdown,
      topFeatures: topFeatures ?? this.topFeatures,
      explanationText: explanationText ?? this.explanationText,
      suggestedSteps: suggestedSteps ?? this.suggestedSteps,
      explanationSource: explanationSource ?? this.explanationSource,
      modelVersion: modelVersion ?? this.modelVersion,
      notes: notes ?? this.notes,
    );
  }
}