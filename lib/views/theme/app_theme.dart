import 'package:flutter/material.dart';

/// Shared dark-mode color tokens aligned with Material Design 3 neutral surfaces.
abstract final class AppColors {
  static const Color background = Color(0xFF0F0F12);
  static const Color surfaceBar = Color(0xFF14151C);
  static const Color surfaceCard = Color(0xFF16171E);
  static const Color surfaceDialog = Color(0xFF1A1B22);

  static const Color brandRed = Color(0xFFFF0033);
  static const Color geniusYellow = Color(0xFFFFCC00);
  static const Color discordBlurple = Color(0xFF5865F2);
  static const Color discordOnline = Color(0xFF23A55A);
  static const Color discordIdle = Color(0xFFF0B232);

  // Foreground alphas tuned for dark-surface readability (no ultra-dim text).
  static const double textSecondaryAlpha = 0.72;
  static const double textMutedAlpha = 0.65;
  static const double lyricInactiveAlpha = 0.52;
  static const double iconInactiveAlpha = 0.60;
  static const double iconSubtleAlpha = 0.45;
}

/// Shared motion durations and curves separating effects (no overshoot) from spatial transitions.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 250);
  static const Duration emphasized = Duration(milliseconds: 350);

  static const Curve effectsCurve = Curves.easeOut;
  static const Curve spatialCurve = Curves.easeOutCubic;
}

/// Material Design 3 dark theme and verified type scale tokens for YTM Desktop Player.
abstract final class AppTheme {
  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandRed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.brandRed,
      onPrimary: Colors.white,
      error: AppColors.brandRed,
      onError: Colors.white,
      surface: AppColors.background,
      surfaceContainerLow: AppColors.surfaceBar,
      surfaceContainer: AppColors.surfaceCard,
      surfaceContainerHigh: AppColors.surfaceDialog,
    );

    const textTheme = TextTheme(
      titleLarge: TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w400, letterSpacing: 0.0),
      titleMedium: TextStyle(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w500, letterSpacing: 0.15),
      titleSmall: TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w500, letterSpacing: 0.1),
      bodyLarge: TextStyle(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w400, letterSpacing: 0.5),
      bodyMedium: TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400, letterSpacing: 0.25),
      bodySmall: TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400, letterSpacing: 0.4),
      labelLarge: TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w500, letterSpacing: 0.1),
      labelMedium: TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500, letterSpacing: 0.5),
      labelSmall: TextStyle(fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w500, letterSpacing: 0.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Segoe UI',
      textTheme: textTheme,
    );
  }
}
