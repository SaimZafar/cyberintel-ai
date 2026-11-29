import 'package:flutter/material.dart';
import '../app/theme.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isDark ? const Color(0xFF332000) : const Color(0xFFFFF3E0),
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: isDark ? AppColors.sevHighDark : AppColors.sevHighLight,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'You are offline. Showing saved data.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.sevHighDark : AppColors.sevHighLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
