import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../app/theme.dart';
import '../models/incident.dart';
import '../models/summary.dart';
import '../providers/app_providers.dart';
import '../widgets/connection_badge.dart';
import '../widgets/offline_banner.dart';
import '../widgets/severity_chip.dart';
import '../widgets/state_views.dart';
import '../widgets/status_chip.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summaryAsync = ref.watch(summaryProvider);
    final incidentsAsync = ref.watch(incidentListProvider);
    final demoState = ref.watch(demoToolsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          summaryAsync.when(
            data: (summary) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ConnectionBadge(
                status: demoState.forceOffline
                    ? ConnectionStateStatus.offline
                    : summary.connection,
              ),
            ),
            loading: () => const Padding(
              padding: EdgeInsets.only(right: 16),
              child: ConnectionBadge(status: ConnectionStateStatus.live),
            ),
            error: (err, stack) => const Padding(
              padding: EdgeInsets.only(right: 16),
              child: ConnectionBadge(status: ConnectionStateStatus.offline),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (demoState.forceOffline) const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(summaryProvider);
                ref.invalidate(incidentListProvider);
              },
              child: summaryAsync.when(
                loading: () => const LoadingStateView(message: 'Loading telemetry...'),
                error: (err, _) => ErrorStateView(
                  message: err.toString().replaceFirst('Exception: ', ''),
                  onRetry: () {
                    ref.invalidate(summaryProvider);
                    ref.invalidate(incidentListProvider);
                  },
                ),
                data: (summary) {
                  if (summary.isEmpty) {
                    return const EmptyStateView(
                      title: 'All Clear',
                      message: 'No incidents yet. Everything looks quiet.',
                      icon: Icons.shield_rounded,
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      // 2x2 Severity Grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildSeverityCard(
                              context: context,
                              ref: ref,
                              severity: Severity.critical,
                              count: summary.critical,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSeverityCard(
                              context: context,
                              ref: ref,
                              severity: Severity.high,
                              count: summary.high,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSeverityCard(
                              context: context,
                              ref: ref,
                              severity: Severity.medium,
                              count: summary.medium,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSeverityCard(
                              context: context,
                              ref: ref,
                              severity: Severity.low,
                              count: summary.low,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Events Processed Banner Card
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceCard : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 20,
                                  color: isDark
                                      ? AppColors.primaryTealLight
                                      : AppColors.primaryTeal,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Events Processed',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              NumberFormat('#,###').format(summary.eventsProcessed),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.primaryTealLight
                                    : AppColors.primaryTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Severity Breakdown Chart
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceCard : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Incidents per Severity',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 140,
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  maxY: ([
                                        summary.critical,
                                        summary.high,
                                        summary.medium,
                                        summary.low,
                                      ].reduce((a, b) => a > b ? a : b) +
                                      3)
                                      .toDouble(),
                                  barTouchData: BarTouchData(
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                        final names = ['Low', 'Med', 'High', 'Crit'];
                                        return BarTooltipItem(
                                          '${names[group.x]}: ${rod.toY.toInt()}',
                                          const TextStyle(color: Colors.white, fontSize: 12),
                                        );
                                      },
                                    ),
                                  ),
                                  titlesData: FlTitlesData(
                                    show: true,
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (val, meta) {
                                          final style = TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isDark
                                                ? AppColors.darkTextSecondary
                                                : AppColors.lightTextSecondary,
                                          );
                                          return SideTitleWidget(
                                            meta: meta,
                                            child: Text(
                                              switch (val.toInt()) {
                                                0 => 'Low',
                                                1 => 'Med',
                                                2 => 'High',
                                                3 => 'Crit',
                                                _ => '',
                                              },
                                              style: style,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    leftTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    topTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                  ),
                                  gridData: const FlGridData(show: false),
                                  borderData: FlBorderData(show: false),
                                  barGroups: [
                                    _buildBarGroup(0, summary.low.toDouble(),
                                        AppColors.severityColor(Severity.low, isDark)),
                                    _buildBarGroup(1, summary.medium.toDouble(),
                                        AppColors.severityColor(Severity.medium, isDark)),
                                    _buildBarGroup(2, summary.high.toDouble(),
                                        AppColors.severityColor(Severity.high, isDark)),
                                    _buildBarGroup(3, summary.critical.toDouble(),
                                        AppColors.severityColor(Severity.critical, isDark)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Recent Incidents Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Incidents',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              ref.read(incidentFiltersProvider.notifier).clear();
                              context.go('/incidents');
                            },
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Recent Incidents List (5 items)
                      incidentsAsync.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.0),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        error: (e, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'Failed to load recent incidents',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.lightTextMuted,
                              ),
                            ),
                          ),
                        ),
                        data: (incidents) {
                          final recent = incidents.take(5).toList();
                          if (recent.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'No incidents recorded.',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ),
                            );
                          }

                          return Column(
                            children: recent.map((incident) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: _buildRecentIncidentTile(context, incident, isDark),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 22,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  Widget _buildSeverityCard({
    required BuildContext context,
    required WidgetRef ref,
    required Severity severity,
    required int count,
    required bool isDark,
  }) {
    final color = AppColors.severityColor(severity, isDark);

    return InkWell(
      onTap: () {
        ref.read(incidentFiltersProvider.notifier).clear();
        ref.read(incidentFiltersProvider.notifier).setSeverity(severity.label);
        context.go('/incidents');
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceCard : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.35 : 0.25),
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  severity.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: color,
                  ),
                ),
                Icon(severity.icon, size: 16, color: color),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentIncidentTile(BuildContext context, Incident incident, bool isDark) {
    return Material(
      color: isDark ? AppColors.darkSurfaceCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/incident/${incident.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              // Severity Indicator Bar on Left
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.severityColor(incident.severity, isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          incident.displayTitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        Text(
                          _formatTimeAgo(incident.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        SeverityChip(severity: incident.severity, compact: true),
                        const SizedBox(width: 8),
                        StatusChip(status: incident.status, compact: true),
                        const Spacer(),
                        Text(
                          incident.sourceId,
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes.clamp(1, 59)}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
