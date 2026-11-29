import 'package:flutter/material.dart';

/// Unified Design System color tokens shared across all 6 NutriVision modules.
abstract final class AppColors {
  // Modern Dark Mode tokens (strictly preserved)
  static const Color background = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color border = Color(0xFF334155);
  static const Color primary = Color(0xFF10B981);

  // Clean Light Mode tokens
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Macros colors (strictly fixed across the app)
  static const Color protein = Color(0xFF3B82F6);
  static const Color carbs = Color(0xFFF59E0B);
  static const Color fats = Color(0xFFEF4444);

  // Typography & contrast tokens
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color onPrimary = Color(0xFFF8FAFC);

  // Utility overlays
  static const Color scannerScrim = Color(0xAA0F172A);
  static const Color primaryGlow = Color(0x2810B981);
}

/// Adaptive theme color getters resolved from active [ThemeData.brightness].
extension AppThemeColorsX on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get bgColor =>
      isDarkMode ? AppColors.background : AppColors.lightBackground;

  Color get surfaceColor =>
      isDarkMode ? AppColors.surface : AppColors.lightSurface;

  Color get borderColor =>
      isDarkMode ? AppColors.border : AppColors.lightBorder;

  Color get textPrimaryColor =>
      isDarkMode ? AppColors.textPrimary : AppColors.lightTextPrimary;

  Color get textSecondaryColor =>
      isDarkMode ? AppColors.textSecondary : AppColors.lightTextSecondary;
}
