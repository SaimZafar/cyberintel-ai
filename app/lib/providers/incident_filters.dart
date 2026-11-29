class IncidentFilters {
  final String severity;
  final String status;
  final String category;
  final String query;

  const IncidentFilters({
    this.severity = 'All',
    this.status = 'All',
    this.category = 'All',
    this.query = '',
  });

  bool get hasActiveFilter =>
      severity != 'All' || status != 'All' || category != 'All' || query.trim().isNotEmpty;

  IncidentFilters copyWith({
    String? severity,
    String? status,
    String? category,
    String? query,
  }) {
    return IncidentFilters(
      severity: severity ?? this.severity,
      status: status ?? this.status,
      category: category ?? this.category,
      query: query ?? this.query,
    );
  }

  IncidentFilters clear() => const IncidentFilters();
}
