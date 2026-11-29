import 'package:flutter/material.dart';
import '../models/incident.dart';

class AppColors {
  // Brand
  static const Color primaryTeal = Color(0xFF005F73);
  static const Color primaryTealLight = Color(0xFF8BD1E8);
  static const Color primaryTealDark = Color(0xFF003642);
  static const Color navy = Color(0xFF0A2540);
  static const Color navyContainer = Color(0xFF314865);

  // Dark Theme Surfaces
  static const Color darkCanvas = Color(0xFF111316);
  static const Color darkSurfaceCard = Color(0xFF1A1D23);
  static const Color darkSurfaceElevated = Color(0xFF22262F);
  static const Color darkBorder = Color(0xFF2E3440);
  static const Color darkTextPrimary = Color(0xFFE2E2E6);
  static const Color darkTextSecondary = Color(0xFFBFC8CC);
  static const Color darkTextMuted = Color(0xFF899296);

  // Light Theme Surfaces
  static const Color lightCanvas = Color(0xFFF8F9FA);
  static const Color lightSurfaceCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF2F6);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF111316);
  static const Color lightTextSecondary = Color(0xFF4A5568);
  static const Color lightTextMuted = Color(0xFF718096);

  // Severity Colors (Light)
  static const Color sevCriticalLight = Color(0xFFB71C1C);
  static const Color sevHighLight = Color(0xFFE65100);
  static const Color sevMediumLight = Color(0xFFF9A825);
  static const Color sevLowLight = Color(0xFF2E7D32);

  // Severity Colors (Dark)
  static const Color sevCriticalDark = Color(0xFFEF9A9A);
  static const Color sevHighDark = Color(0xFFFFB74D);
  static const Color sevMediumDark = Color(0xFFFFE082);
  static const Color sevLowDark = Color(0xFFA5D6A7);

  // Status Colors
  static const Color statusNew = Color(0xFF1976D2);
  static const Color statusConfirmed = Color(0xFFD32F2F);
  static const Color statusFalseAlarm = Color(0xFF757575);
  static const Color statusResolved = Color(0xFF388E3C);

  // Connection Colors
  static const Color connLive = Color(0xFF2E7D32);
  static const Color connReconnecting = Color(0xFFF9A825);
  static const Color connOffline = Color(0xFFB71C1C);

  static Color severityColor(Severity severity, bool isDark) {
    if (isDark) {
      return switch (severity) {
        Severity.critical => sevCriticalDark,
        Severity.high => sevHighDark,
        Severity.medium => sevMediumDark,
        Severity.low => sevLowDark,
      };
    } else {
      return switch (severity) {
        Severity.critical => sevCriticalLight,
        Severity.high => sevHighLight,
        Severity.medium => sevMediumLight,
        Severity.low => sevLowLight,
      };
    }
  }

  static Color statusColor(IncidentStatus status) {
    return switch (status) {
      IncidentStatus.newIncident => statusNew,
      IncidentStatus.confirmed => statusConfirmed,
      IncidentStatus.falseAlarm => statusFalseAlarm,
      IncidentStatus.resolved => statusResolved,
    };
  }
}

class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.light(
      primary: AppColors.primaryTeal,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE0F2F1),
      onPrimaryContainer: AppColors.primaryTeal,
      secondary: AppColors.navy,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightSurfaceElevated,
      surface: AppColors.lightSurfaceCard,
      onSurface: AppColors.lightTextPrimary,
      error: AppColors.sevCriticalLight,
      onError: Colors.white,
      outline: AppColors.lightBorder,
      outlineVariant: const Color(0xFFCBD5E1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightCanvas,
      fontFamily: 'Inter',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightSurfaceCard,
        foregroundColor: AppColors.lightTextPrimary,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.lightTextPrimary,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.lightSurfaceCard,
        indicatorColor: AppColors.primaryTeal.withValues(alpha: 0.15),
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTeal,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.lightTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primaryTeal, size: 24);
          }
          return const IconThemeData(color: AppColors.lightTextSecondary, size: 24);
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primaryTeal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.sevCriticalLight),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.sevCriticalLight, width: 1.5),
        ),
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.lightTextMuted),
        labelStyle: const TextStyle(fontSize: 14, color: AppColors.lightTextSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryTeal,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.dark(
      primary: AppColors.primaryTealLight,
      onPrimary: AppColors.primaryTealDark,
      primaryContainer: AppColors.primaryTeal,
      onPrimaryContainer: AppColors.primaryTealLight,
      secondary: const Color(0xFFB0C8EB),
      onSecondary: AppColors.darkCanvas,
      secondaryContainer: AppColors.darkSurfaceElevated,
      surface: AppColors.darkSurfaceCard,
      onSurface: AppColors.darkTextPrimary,
      error: AppColors.sevCriticalDark,
      onError: AppColors.darkCanvas,
      outline: AppColors.darkBorder,
      outlineVariant: const Color(0xFF3F484C),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkCanvas,
      fontFamily: 'Inter',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurfaceCard,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurfaceCard,
        indicatorColor: AppColors.primaryTeal.withValues(alpha: 0.35),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTealLight,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.darkTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primaryTealLight, size: 24);
          }
          return const IconThemeData(color: AppColors.darkTextSecondary, size: 24);
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primaryTealLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.sevCriticalDark),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.sevCriticalDark, width: 1.5),
        ),
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.darkTextMuted),
        labelStyle: const TextStyle(fontSize: 14, color: AppColors.darkTextSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryTeal,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryTealLight,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
