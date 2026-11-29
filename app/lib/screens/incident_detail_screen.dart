import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../app/theme.dart';
import '../models/incident.dart';
import '../providers/app_providers.dart';
import '../widgets/severity_chip.dart';
import '../widgets/state_views.dart';
import '../widgets/status_chip.dart';

class IncidentDetailScreen extends ConsumerStatefulWidget {
  final int incidentId;

  const IncidentDetailScreen({super.key, required this.incidentId});

  @override
  ConsumerState<IncidentDetailScreen> createState() => _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends ConsumerState<IncidentDetailScreen> {
  final _noteController = TextEditingController();
  bool _isAddingNote = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(IncidentStatus newStatus) async {
    try {
      final repo = ref.read(incidentRepositoryProvider);
      await repo.updateStatus(widget.incidentId, newStatus);

      // Invalidate providers so lists and details update
      ref.invalidate(incidentDetailProvider(widget.incidentId));
      ref.invalidate(incidentListProvider);
      ref.invalidate(summaryProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to ${newStatus.label}'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: AppColors.sevCriticalLight,
        ),
      );
    }
  }

  Future<void> _addNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Write a note first'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isAddingNote = true;
    });

    try {
      final repo = ref.read(incidentRepositoryProvider);
      final currentUser = ref.read(currentUserProvider);
      final author = currentUser?.name ?? 'Analyst One';

      await repo.addNote(widget.incidentId, text, author);
      _noteController.clear();

      ref.invalidate(incidentDetailProvider(widget.incidentId));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note added'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.sevCriticalLight,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingNote = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final incidentAsync = ref.watch(incidentDetailProvider(widget.incidentId));

    return Scaffold(
      appBar: AppBar(
        title: Text('Incident #${widget.incidentId}'),
      ),
      body: incidentAsync.when(
        loading: () => const LoadingStateView(message: 'Loading incident details...'),
        error: (err, _) {
          final isNotFound = err.toString().contains('not found');
          if (isNotFound) {
            return const EmptyStateView(
              title: 'Incident Not Found',
              message: 'The requested incident ID does not exist in the security log.',
              icon: Icons.search_off_rounded,
            );
          }
          return ErrorStateView(
            message: err.toString().replaceFirst('Exception: ', ''),
            onRetry: () => ref.invalidate(incidentDetailProvider(widget.incidentId)),
          );
        },
        data: (incident) {
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Header Card
                      _buildHeaderCard(incident, isDark),
                      const SizedBox(height: 16),

                      // 2. Uncertainty Note (Rule 10.1: only when confident is false)
                      if (!incident.confident) ...[
                        _buildUncertaintyBanner(incident, isDark),
                        const SizedBox(height: 16),
                      ],

                      // 3. Severity Breakdown Card
                      _buildSeverityBreakdown(incident, isDark),
                      const SizedBox(height: 16),

                      // 4. Main Reasons (Top Features)
                      _buildMainReasons(incident, isDark),
                      const SizedBox(height: 16),

                      // 5. Raw Evidence (Collapsible)
                      _buildRawEvidence(incident, isDark),
                      const SizedBox(height: 16),

                      // 6. Explanation (Generated)
                      _buildExplanationSection(incident, isDark),
                      const SizedBox(height: 16),

                      // 7. Analyst Notes Section
                      _buildNotesSection(incident, isDark),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // 8. Sticky Action Bar at Bottom
              _buildStickyActionBar(incident, isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderCard(Incident incident, bool isDark) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  incident.displayTitle,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.2,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ),
              StatusChip(status: incident.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SeverityChip(severity: incident.severity, score: incident.severityScore),
              const SizedBox(width: 12),
              Icon(
                Icons.schedule,
                size: 15,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
              const SizedBox(width: 4),
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(incident.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.terminal,
                size: 15,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'Source Host: ${incident.sourceId}',
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              const Spacer(),
              Text(
                'Model: ${incident.modelVersion}',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUncertaintyBanner(Incident incident, bool isDark) {
    final familyText = incident.family ?? 'Exploit-type';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF332000) : const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (isDark ? AppColors.sevMediumDark : AppColors.sevMediumLight).withValues(alpha: 0.7),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: isDark ? AppColors.sevMediumDark : AppColors.sevMediumLight,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Uncertain Classification',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.sevMediumDark : AppColors.sevMediumLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The specific attack type is uncertain. Treat this as an $familyText attack until an analyst confirms it.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityBreakdown(Incident incident, bool isDark) {
    final b = incident.severityBreakdown;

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
            'Severity Score Breakdown (${incident.severityScore.toStringAsFixed(1)})',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _buildBreakdownBar('Confidence (40%)', b.confidence, isDark),
          const SizedBox(height: 10),
          _buildBreakdownBar('Anomaly Score (30%)', b.anomaly, isDark),
          const SizedBox(height: 10),
          _buildBreakdownBar('Attack Category Weight (30%)', b.categoryWeight, isDark),
          const SizedBox(height: 14),
          Text(
            'Severity = 40% confidence + 30% anomaly + 30% attack weight',
            style: TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownBar(String label, double val, bool isDark) {
    final percent = (val * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: val.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(
              isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainReasons(Incident incident, bool isDark) {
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
            'Main Reasons (Top Contributing Features)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 14),
          if (incident.topFeatures.isEmpty)
            Text(
              'No individual feature contributions recorded.',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            )
          else
            ...incident.topFeatures.map((f) => _buildFeatureItem(f, isDark)),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(TopFeature f, bool isDark) {
    final isSupports = f.supports;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSupports
                      ? (isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight)
                          .withValues(alpha: 0.15)
                      : (isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  f.direction.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSupports
                        ? (isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight)
                        : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                f.name,
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                ),
              ),
              const Spacer(),
              Text(
                '${(f.contribution * 100).round()}% weight',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            f.text,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: f.contribution.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                isSupports
                    ? (isDark ? AppColors.sevCriticalDark : AppColors.sevCriticalLight)
                    : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRawEvidence(Incident incident, bool isDark) {
    return Material(
      color: isDark ? AppColors.darkSurfaceCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(
              'Raw Evidence & Telemetry',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
            subtitle: Text(
              'Feature name-value pairs extracted from flow',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    ...incident.topFeatures.map((f) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              f.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontFamily: 'monospace',
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                            Text(
                              f.value.toString(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExplanationSection(Incident incident, bool isDark) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Explanation (generated)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryTeal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  incident.explanationSource.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            incident.explanationText,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'These reasons show what the model relied on, not proof of malicious intent.',
            style: TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Suggested Steps',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...incident.suggestedSteps.map((step) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      step,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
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

  Widget _buildNotesSection(Incident incident, bool isDark) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Analyst Notes (${incident.notes.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              Icon(
                Icons.comment_outlined,
                size: 18,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Add Note Input & Button
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    hintText: 'Record triage observations...',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _isAddingNote ? null : _addNote,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                child: _isAddingNote
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Add Note'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Notes List
          if (incident.notes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                'No notes logged for this incident yet.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ),
            )
          else
            ...incident.notes.map((note) {
              return Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          note.userName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.primaryTealLight : AppColors.primaryTeal,
                          ),
                        ),
                        Text(
                          DateFormat('HH:mm:ss').format(note.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      note.noteText,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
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

  Widget _buildStickyActionBar(Incident incident, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceCard : Colors.white,
        border: Border(top: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? AppColors.sevCriticalDark : AppColors.statusConfirmed,
                  side: BorderSide(
                    color: isDark ? AppColors.sevCriticalDark : AppColors.statusConfirmed,
                  ),
                ),
                onPressed: () => _updateStatus(IncidentStatus.confirmed),
                child: const Text('Confirmed'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? const Color(0xFFBDBDBD) : AppColors.statusFalseAlarm,
                  side: BorderSide(
                    color: isDark ? const Color(0xFF9E9E9E) : AppColors.statusFalseAlarm,
                  ),
                ),
                onPressed: () => _updateStatus(IncidentStatus.falseAlarm),
                child: const Text('False Alarm'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.statusResolved,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _updateStatus(IncidentStatus.resolved),
                child: const Text('Resolved'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
