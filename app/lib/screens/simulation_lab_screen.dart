import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme.dart';
import '../models/simulation_status.dart';
import '../providers/app_providers.dart';

class SimulationLabScreen extends ConsumerWidget {
  const SimulationLabScreen({super.key});

  static const _scenarios = ['Normal', 'DoS', 'Reconnaissance', 'Exploits'];
  static const _intensities = ['Low', 'Medium', 'High'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final simStatus = ref.watch(simulationProvider);
    final simNotifier = ref.read(simulationProvider.notifier);

    final isRunning = simStatus.isRunning;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulation Lab'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.sevHighDark : AppColors.sevHighLight).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: (isDark ? AppColors.sevHighDark : AppColors.sevHighLight).withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_person_outlined,
                  size: 13,
                  color: isDark ? AppColors.sevHighDark : AppColors.sevHighLight,
                ),
                const SizedBox(width: 4),
                Text(
                  'ADMIN ENCLAVE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.sevHighDark : AppColors.sevHighLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Safety Disclaimer Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceCard : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.security_update_good_outlined,
                    size: 18,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This replays recorded public dataset records. It does not scan or attack any real system.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Scenario Selector Card
            _buildControlCard(
              context,
              title: 'Replay Scenario Vector',
              subtitle: 'Select network event attack category to synthesize',
              isDark: isDark,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _scenarios.map((sc) {
                  final isSelected = simStatus.scenario == sc;
                  return ChoiceChip(
                    label: Text(sc),
                    selected: isSelected,
                    onSelected: isRunning ? null : (_) => simNotifier.setScenario(sc),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Intensity Selector Card
            _buildControlCard(
              context,
              title: 'Injection Intensity',
              subtitle: 'Stream velocity: Low (2/s), Medium (5/s), High (10/s). Sends 200 events.',
              isDark: isDark,
              child: Row(
                children: _intensities.map((intensity) {
                  final isSelected = simStatus.intensity == intensity;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: ChoiceChip(
                        label: Center(child: Text(intensity)),
                        selected: isSelected,
                        onSelected: isRunning ? null : (_) => simNotifier.setIntensity(intensity),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Execution Dashboard Card
            Container(
              padding: const EdgeInsets.all(20),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Replay Engine State',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      _buildStateBadge(simStatus.state, isDark),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Progress Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Events Sent: ${simStatus.eventsSent} / ${simStatus.eventsTotal}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      Text(
                        '${(simStatus.progress * 100).toInt()}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: simStatus.progress,
                      minHeight: 10,
                      backgroundColor: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.lightSurfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Controls: Start and Stop buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isRunning ? null : () => simNotifier.start(),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Start Replay'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight,
                            side: BorderSide(
                              color: isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight,
                            ),
                          ),
                          onPressed: !isRunning ? null : () => simNotifier.stop(),
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text('Stop Replay'),
                        ),
                      ),
                    ],
                  ),
                  if (simStatus.error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      simStatus.error!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStateBadge(SimulationState state, bool isDark) {
    final (color, label) = switch (state) {
      SimulationState.idle => (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted, 'Idle'),
      SimulationState.running => (AppColors.connLive, 'Running'),
      SimulationState.stopped => (isDark ? AppColors.sevHighDark : AppColors.sevHighLight, 'Stopped'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
    required bool isDark,
  }) {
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
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}