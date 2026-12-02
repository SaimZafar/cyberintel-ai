import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../app/theme.dart';
import '../models/analytics.dart';
import '../models/incident.dart';
import '../providers/app_providers.dart';
import '../widgets/offline_banner.dart';
import '../widgets/state_views.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final range = ref.watch(analyticsRangeProvider);
    final analyticsAsync = ref.watch(analyticsProvider);
    final demoState = ref.watch(demoToolsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Analytics'),
      ),
      body: Column(
        children: [
          if (demoState.forceOffline) const OfflineBanner(),

          // Range Selector Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                _buildRangeChip(ref, 'today', 'Today', range, isDark),
                const SizedBox(width: 8),
                _buildRangeChip(ref, '7d', '7 Days', range, isDark),
                const SizedBox(width: 8),
                _buildRangeChip(ref, '30d', '30 Days', range, isDark),
              ],
            ),
          ),
          const Divider(),

          // Content
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(analyticsProvider);
              },
              child: analyticsAsync.when(
                loading: () => const LoadingStateView(message: 'Generating threat analytics...'),
                error: (err, _) => ErrorStateView(
                  message: err.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(analyticsProvider),
                ),
                data: (data) {
                  final dataset = data.getForRange(range);
                  if (dataset.isEmpty) {
                    return const EmptyStateView(
                      title: 'No Telemetry',
                      message: 'Not enough data yet.',
                      icon: Icons.analytics_outlined,
                    );
                  }

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // 1. Attack Types Breakdown (Sorted Horizontal Bars)
                      _buildAttackTypesCard(dataset.byCategory, isDark),
                      const SizedBox(height: 16),

                      // 2. Incidents Over Time (Line Chart)
                      _buildOverTimeChart(dataset.overTime, isDark),
                      const SizedBox(height: 16),

                      // 3. Severity Distribution (Donut / Pie Chart)
                      _buildSeverityDistributionCard(dataset.bySeverity, isDark),
                      const SizedBox(height: 16),

                      // 4. Most Affected Services (Ranked List)
                      _buildTopServicesCard(dataset.topServices, isDark),
                      const SizedBox(height: 24),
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

  Widget _buildRangeChip(
    WidgetRef ref,
    String key,
    String label,
    String selectedRange,
    bool isDark,
  ) {
    final isSelected = key == selectedRange;

    return Expanded(
      child: FilterChip(
        label: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        selected: isSelected,
        onSelected: (_) {
          ref.read(analyticsRangeProvider.notifier).setRange(key);
        },
        backgroundColor: isDark ? AppColors.darkSurfaceCard : Colors.white,
        selectedColor: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
            .withValues(alpha: 0.2),
      ),
    );
  }

  Widget _buildAttackTypesCard(Map<String, int> byCategory, bool isDark) {
    final sorted = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.isNotEmpty ? sorted.first.value : 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attack Types (Frequency)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...sorted.map((e) {
            final percent = maxVal > 0 ? (e.value / maxVal) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        e.key,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      Text(
                        '${e.value} ${e.value == 1 ? 'event' : 'events'}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: percent.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOverTimeChart(List<OverTimePoint> points, bool isDark) {
    final maxY = points.isNotEmpty
        ? (points.map((p) => p.count).reduce((a, b) => a > b ? a : b) * 1.25)
        : 10.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Incidents Over Time',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                maxY: maxY,
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (val) => FlLine(
                    color: (isDark ? AppColors.darkBorder : AppColors.lightBorder).withValues(alpha: 0.5),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, meta) {
                        return Text(
                          val.toInt().toString(),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < points.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Text(
                              points[idx].label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: points.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), e.value.count.toDouble());
                    }).toList(),
                    isCurved: true,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                        strokeWidth: 1.5,
                        strokeColor: isDark ? AppColors.darkSurfaceCard : Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                          .withValues(alpha: 0.15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityDistributionCard(Map<String, int> bySeverity, bool isDark) {
    final low = bySeverity['Low'] ?? 0;
    final med = bySeverity['Medium'] ?? 0;
    final high = bySeverity['High'] ?? 0;
    final crit = bySeverity['Critical'] ?? 0;
    final total = low + med + high + crit;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Severity Distribution (Total: $total)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Pie/Donut Chart
              SizedBox(
                width: 110,
                height: 110,
                child: total == 0
                    ? const Center(child: Text('0'))
                    : PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 28,
                          sections: [
                            PieChartSectionData(
                              value: crit.toDouble(),
                              color: AppColors.severityColor(Severity.critical, isDark),
                              radius: 20,
                              showTitle: false,
                            ),
                            PieChartSectionData(
                              value: high.toDouble(),
                              color: AppColors.severityColor(Severity.high, isDark),
                              radius: 20,
                              showTitle: false,
                            ),
                            PieChartSectionData(
                              value: med.toDouble(),
                              color: AppColors.severityColor(Severity.medium, isDark),
                              radius: 20,
                              showTitle: false,
                            ),
                            PieChartSectionData(
                              value: low.toDouble(),
                              color: AppColors.severityColor(Severity.low, isDark),
                              radius: 20,
                              showTitle: false,
                            ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: 20),
              // Legend
              Expanded(
                child: Column(
                  children: [
                    _buildLegendRow('Critical', crit, AppColors.severityColor(Severity.critical, isDark), isDark),
                    const SizedBox(height: 6),
                    _buildLegendRow('High', high, AppColors.severityColor(Severity.high, isDark), isDark),
                    const SizedBox(height: 6),
                    _buildLegendRow('Medium', med, AppColors.severityColor(Severity.medium, isDark), isDark),
                    const SizedBox(height: 6),
                    _buildLegendRow('Low', low, AppColors.severityColor(Severity.low, isDark), isDark),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(String label, int count, Color color, bool isDark) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
          ),
        ),
        const Spacer(),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildTopServicesCard(List<ServicePoint> services, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Most Affected Services',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...services.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final item = entry.value;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '#$rank',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    item.service.toUpperCase(),
                    style: TextStyle(
                      fontSize: 13,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${item.count} attacks',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
