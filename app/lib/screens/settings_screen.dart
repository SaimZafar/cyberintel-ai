import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../providers/app_providers.dart';
import '../services/biometric_service.dart';
import '../widgets/offline_banner.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of CyberIntel AI?'),
        content: const Text('You will need to re-authenticate with your security credentials.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.sevCriticalLight,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final authRepo = ref.read(authRepositoryProvider);
              await authRepo.clearSavedLogin();
              ref.read(currentUserProvider.notifier).setUser(null);
              if (context.mounted) {
                context.go('/login');
              }
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeModeProvider);
    final userAlertLevel = ref.watch(userAlertLevelProvider);
    final serverAlertLevel = ref.watch(serverAlertLevelProvider);
    final demoState = ref.watch(demoToolsProvider);

    final isAdmin = currentUser?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Column(
        children: [
          if (demoState.forceOffline) const OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Account Section Card
                _buildSectionCard(
                  context,
                  title: 'Analyst Profile',
                  icon: Icons.person_outline,
                  isDark: isDark,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                            .withValues(alpha: 0.2),
                        child: Text(
                          (currentUser?.name.isNotEmpty ?? false)
                              ? currentUser!.name.substring(0, 1).toUpperCase()
                              : 'A',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentUser?.name ?? 'Alex Mercer',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currentUser?.email ?? 'analyst@cyberintel.test',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isAdmin
                                    ? (isDark ? AppColors.sevHighDark : AppColors.sevHighLight)
                                        .withValues(alpha: 0.15)
                                    : (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                                        .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                currentUser?.role.displayTitle ?? 'Security Analyst',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isAdmin
                                      ? (isDark ? AppColors.sevHighDark : AppColors.sevHighLight)
                                      : (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Notification Preferences
                _buildSectionCard(
                  context,
                  title: 'Notification Filter',
                  icon: Icons.notifications_active_outlined,
                  isDark: isDark,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Minimum Alert Ingestion Level',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('High & Critical')),
                              selected: userAlertLevel == 'High and Critical',
                              onSelected: (selected) {
                                if (serverAlertLevel == 'Critical') {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Server policy restricts alerts to Critical only.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                ref
                                    .read(userAlertLevelProvider.notifier)
                                    .setLevel('High and Critical');
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Critical Only')),
                              selected: userAlertLevel == 'Critical only',
                              onSelected: (_) {
                                ref
                                    .read(userAlertLevelProvider.notifier)
                                    .setLevel('Critical only');
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Appearance & Security
                _buildSectionCard(
                  context,
                  title: 'Appearance & Security',
                  icon: Icons.palette_outlined,
                  isDark: isDark,
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Dark Mode Console'),
                        subtitle: const Text('Optimized for low-light SOC triage'),
                        value: themeMode == ThemeMode.dark,
                        onChanged: (_) {
                          ref.read(themeModeProvider.notifier).toggleTheme();
                        },
                      ),
                      const Divider(),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Biometric Authentication'),
                        subtitle: const Text('Require fingerprint / Face ID on app resume'),
                        value: ref.watch(biometricEnabledProvider),
                        onChanged: (val) async {
                          final service = ref.read(biometricServiceProvider);
                          final messenger = ScaffoldMessenger.of(context);
                          if (val) {
                            // Turning it on needs a real confirmation from the phone.
                            if (!await service.isAvailable()) {
                              messenger.showSnackBar(const SnackBar(
                                content: Text(
                                    'Set up a fingerprint or screen lock in your phone settings first.'),
                              ));
                              return;
                            }
                            final r = await service.authenticate(
                                reason: 'Confirm to turn on biometric unlock');
                            if (!r.ok) {
                              if (r.message != null) {
                                messenger.showSnackBar(SnackBar(content: Text(r.message!)));
                              }
                              return;
                            }
                          }
                          await ref.read(biometricEnabledProvider.notifier).set(val);
                          messenger.showSnackBar(SnackBar(
                            content: Text('Biometric unlock ${val ? "enabled" : "disabled"}'),
                            duration: const Duration(seconds: 1),
                          ));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Demo Tools (For Evaluation & Screenshots)
                _buildSectionCard(
                  context,
                  title: 'Demo & Evaluation Tools',
                  icon: Icons.developer_mode,
                  isDark: isDark,
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Simulate Offline Mode'),
                        subtitle: const Text('Displays offline banner and telemetry state'),
                        value: demoState.forceOffline,
                        onChanged: (val) {
                          ref.read(demoToolsProvider.notifier).toggleOffline(val);
                        },
                      ),
                      const Divider(),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Force Error State'),
                        subtitle: const Text('Triggers error screens with retry buttons'),
                        value: demoState.forceError,
                        onChanged: (val) {
                          ref.read(demoToolsProvider.notifier).toggleError(val);
                        },
                      ),
                      const Divider(),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Force Empty State'),
                        subtitle: const Text('Shows empty dataset views'),
                        value: demoState.forceEmpty,
                        onChanged: (val) {
                          ref.read(demoToolsProvider.notifier).toggleEmpty(val);
                        },
                      ),
                    ],
                  ),
                ),

                // 5. Admin Only Section (Completely Hidden for Analysts!)
                if (isAdmin) ...[
                  const SizedBox(height: 16),
                  _buildSectionCard(
                    context,
                    title: 'Admin Controls',
                    icon: Icons.admin_panel_settings_outlined,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Server Alert Enforcement Level',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isDark ? AppColors.sevHighDark : AppColors.sevHighLight)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'ADMIN ONLY',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.sevHighDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(child: Text('High')),
                                selected: serverAlertLevel == 'High',
                                onSelected: (_) {
                                  ref
                                      .read(serverAlertLevelProvider.notifier)
                                      .setLevel('High');
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(child: Text('Critical')),
                                selected: serverAlertLevel == 'Critical',
                                onSelected: (_) {
                                  ref
                                      .read(serverAlertLevelProvider.notifier)
                                      .setLevel('Critical');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Server policy updated: Analysts restricted to Critical only.',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTeal.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.science_outlined,
                              color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                            ),
                          ),
                          title: const Text('Simulation Lab'),
                          subtitle: const Text('Replay dataset attack streams & stress tests'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/simulation'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // 6. Logout Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight,
                    side: BorderSide(
                      color: (isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight)
                          .withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => _showLogoutDialog(context, ref),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Log Out of CyberIntel AI'),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
    required bool isDark,
  }) {
    return Material(
      color: isDark ? AppColors.darkSurfaceCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}