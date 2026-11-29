import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../models/incident.dart';

class StatusChip extends StatelessWidget {
  final IncidentStatus status;
  final bool compact;

  const StatusChip({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = AppColors.statusColor(status);

    Color bg;
    Color border;
    Color textColor;

    switch (status) {
      case IncidentStatus.newIncident:
        bg = color;
        border = color;
        textColor = Colors.white;
        break;
      case IncidentStatus.confirmed:
        bg = color.withValues(alpha: isDark ? 0.20 : 0.10);
        border = color;
        textColor = isDark ? const Color(0xFFEF9A9A) : color;
        break;
      case IncidentStatus.falseAlarm:
        bg = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03);
        border = isDark ? const Color(0xFF9E9E9E) : const Color(0xFF757575);
        textColor = isDark ? const Color(0xFFBDBDBD) : const Color(0xFF616161);
        break;
      case IncidentStatus.resolved:
        bg = color.withValues(alpha: isDark ? 0.20 : 0.10);
        border = color;
        textColor = isDark ? const Color(0xFFA5D6A7) : color;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w600,
          color: textColor,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
