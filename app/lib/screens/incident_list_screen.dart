import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app/theme.dart';
import '../models/incident.dart';
import '../providers/app_providers.dart';
import '../widgets/offline_banner.dart';
import '../widgets/severity_chip.dart';
import '../widgets/state_views.dart';
import '../widgets/status_chip.dart';

class IncidentListScreen extends ConsumerStatefulWidget {
  const IncidentListScreen({super.key});

  @override
  ConsumerState<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends ConsumerState<IncidentListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounceTimer;

  static const _categories = [
    'Normal',
    'Generic',
    'Exploits',
    'Fuzzers',
    'DoS',
    'Reconnaissance',
    'Analysis',
    'Backdoor',
    'Shellcode',
    'Worms',
  ];

  @override
  void initState() {
    super.initState();
    final filters = ref.read(incidentFiltersProvider);
    _searchController.text = filters.query;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      ref.read(incidentFiltersProvider.notifier).setQuery(query);
    });
  }

  void _showCategoryBottomSheet(BuildContext context) {
    final currentCategory = ref.read(incidentFiltersProvider).category;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter by Attack Category',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      if (currentCategory != 'All')
                        TextButton(
                          onPressed: () {
                            ref.read(incidentFiltersProvider.notifier).setCategory('All');
                            Navigator.pop(ctx);
                          },
                          child: const Text('Reset'),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        title: const Text('All Categories'),
                        trailing: currentCategory == 'All'
                            ? const Icon(Icons.check, color: AppColors.primaryTeal)
                            : null,
                        onTap: () {
                          ref.read(incidentFiltersProvider.notifier).setCategory('All');
                          Navigator.pop(ctx);
                        },
                      ),
                      ..._categories.map((cat) {
                        final isSelected = currentCategory.toLowerCase() == cat.toLowerCase();
                        return ListTile(
                          title: Text(cat),
                          trailing: isSelected
                              ? const Icon(Icons.check, color: AppColors.primaryTeal)
                              : null,
                          onTap: () {
                            ref.read(incidentFiltersProvider.notifier).setCategory(cat);
                            Navigator.pop(ctx);
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filters = ref.watch(incidentFiltersProvider);
    final incidentsAsync = ref.watch(incidentListProvider);
    final demoState = ref.watch(demoToolsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Incident Log'),
        actions: [
          if (filters.hasActiveFilter)
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                ref.read(incidentFiltersProvider.notifier).clear();
              },
              icon: const Icon(Icons.clear_all, size: 18),
              label: const Text('Clear'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (demoState.forceOffline) const OfflineBanner(),

          // Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by attack type, host or ID...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(incidentFiltersProvider.notifier).setQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Horizontal Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                // Category Filter Chip (Bottom sheet trigger)
                FilterChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(filters.category == 'All' ? 'Category' : filters.category),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ],
                  ),
                  selected: filters.category != 'All',
                  onSelected: (_) => _showCategoryBottomSheet(context),
                  backgroundColor: isDark ? AppColors.darkSurfaceCard : Colors.white,
                  selectedColor: AppColors.primaryTeal.withValues(alpha: 0.2),
                ),
                const SizedBox(width: 8),

                // Severity Filter Chips
                ...['All', 'Critical', 'High', 'Medium', 'Low'].map((sev) {
                  final isSelected = filters.severity == sev;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: FilterChip(
                      label: Text(sev),
                      selected: isSelected,
                      onSelected: (selected) {
                        ref.read(incidentFiltersProvider.notifier).setSeverity(sev);
                      },
                      backgroundColor: isDark ? AppColors.darkSurfaceCard : Colors.white,
                      selectedColor: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                          .withValues(alpha: 0.2),
                    ),
                  );
                }),

                // Status Filter Chips
                ...['All', 'New', 'Confirmed', 'False Alarm', 'Resolved'].map((stat) {
                  final isSelected = filters.status == stat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: FilterChip(
                      label: Text(stat),
                      selected: isSelected,
                      onSelected: (selected) {
                        ref.read(incidentFiltersProvider.notifier).setStatus(stat);
                      },
                      backgroundColor: isDark ? AppColors.darkSurfaceCard : Colors.white,
                      selectedColor: (isDark ? AppColors.primaryTealLight : AppColors.primaryTeal)
                          .withValues(alpha: 0.2),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(),

          // Incident List Body with RefreshIndicator
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(incidentListProvider);
              },
              child: incidentsAsync.when(
                loading: () => const LoadingStateView(message: 'Loading incidents...'),
                error: (err, _) => ErrorStateView(
                  message: err.toString().replaceFirst('Exception: ', ''),
                  onRetry: () => ref.invalidate(incidentListProvider),
                ),
                data: (incidents) {
                  if (incidents.isEmpty) {
                    if (filters.hasActiveFilter) {
                      return EmptyStateView(
                        title: 'No Matches',
                        message: 'No incidents match your filters.',
                        icon: Icons.search_off_rounded,
                        actionLabel: 'Clear filters',
                        onAction: () {
                          _searchController.clear();
                          ref.read(incidentFiltersProvider.notifier).clear();
                        },
                      );
                    }
                    return const EmptyStateView(
                      title: 'No Incidents',
                      message: 'No incidents yet. Everything looks quiet.',
                      icon: Icons.security,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: incidents.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      final item = incidents[index];
                      return _buildIncidentRow(context, item, isDark);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentRow(BuildContext context, Incident incident, bool isDark) {
    return Material(
      color: isDark ? AppColors.darkSurfaceCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/incident/${incident.id}'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Title, Timestamp
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      incident.displayTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                  ),
                  Text(
                    _formatTimeAgo(incident.createdAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Chips & Source ID
              Row(
                children: [
                  SeverityChip(severity: incident.severity, compact: true),
                  const SizedBox(width: 8),
                  StatusChip(status: incident.status, compact: true),
                  const Spacer(),
                  Icon(
                    Icons.terminal_outlined,
                    size: 14,
                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    incident.sourceId,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                ],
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
