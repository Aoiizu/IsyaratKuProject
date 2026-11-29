import 'package:flutter/material.dart';

class AppColors {
  static const ink = Color(0xFF1B1B3A);
  static const primary = Color(0xFF2F3FBF); // indigo
  static const primarySoft = Color(0xFFE3E6FB);
  static const accent = Color(0xFFFFB627); // marigold
  static const background = Color(0xFFF7F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const muted = Color(0xFF6B6D85);
  static const line = Color(0xFFE4E3EE);
}

class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: AppColors.ink,
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primarySoft,
        height: 68,
      ),
    );
  }
}
