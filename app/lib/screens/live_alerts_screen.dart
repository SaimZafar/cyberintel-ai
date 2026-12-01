import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../app/theme.dart';
import '../models/incident.dart';
import '../models/summary.dart';
import '../providers/app_providers.dart';
import '../widgets/connection_badge.dart';
import '../widgets/offline_banner.dart';
import '../widgets/severity_chip.dart';
import '../widgets/state_views.dart';

class LiveAlertsScreen extends ConsumerWidget {
  const LiveAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final liveState = ref.watch(liveAlertsProvider);
    final userLevel = ref.watch(userAlertLevelProvider);
    final demoState = ref.watch(demoToolsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Alerts'),
        actions: [
          IconButton(
            icon: Icon(
              liveState.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 24,
            ),
            tooltip: liveState.isPaused ? 'Resume stream' : 'Pause stream',
            onPressed: () {
              ref.read(liveAlertsProvider.notifier).togglePause();
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ConnectionBadge(
              status: demoState.forceOffline
                  ? ConnectionStateStatus.offline
                  : liveState.connectionStatus,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (demoState.forceOffline) const OfflineBanner(),

          // Stream Info Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
            child: Row(
              children: [
                Icon(
                  liveState.isPaused ? Icons.pause_circle_outline : Icons.sensors_rounded,
                  size: 16,
                  color: liveState.isPaused
                      ? (isDark ? AppColors.sevHighDark : AppColors.sevHighLight)
                      : (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal),
                ),
                const SizedBox(width: 8),
                Text(
                  liveState.isPaused ? 'Stream Paused' : (liveState.connectionStatus.name == 'live' ? 'Live feed connected': 'Reconnecting to server...'),                  
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.darkSurfaceCard : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: Text(
                    'Filter: $userLevel',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Alerts List
          Expanded(
            child: liveState.alerts.isEmpty
                ? const EmptyStateView(
                    title: 'Waiting for Alerts',
                    message: 'No incoming alerts matching your notification threshold right now.',
                    icon: Icons.notifications_none_rounded,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: liveState.alerts.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      final item = liveState.alerts[index];
                      return _buildAlertCard(context, item, isDark);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(BuildContext context, Incident incident, bool isDark) {
    final sevColor = AppColors.severityColor(incident.severity, isDark);

    return Material(
      color: isDark ? AppColors.darkSurfaceCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/incident/${incident.id}'),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Severity left color edge
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: sevColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              incident.displayTitle,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                            Text(
                              DateFormat('HH:mm:ss').format(incident.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          incident.explanationText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            SeverityChip(
                              severity: incident.severity,
                              score: incident.severityScore,
                              compact: true,
                            ),
                            const Spacer(),
                            Text(
                              'Target: ${incident.sourceId}',
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
