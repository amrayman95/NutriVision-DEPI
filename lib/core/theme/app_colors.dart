import 'package:flutter/material.dart';

/// Unified Design System color tokens shared across all 6 NutriVision modules.
abstract final class AppColors {
  static const Color background = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color border = Color(0xFF334155);
  static const Color primary = Color(0xFF10B981);

  // Macros colors (strictly fixed across the app)
  static const Color protein = Color(0xFF3B82F6);
  static const Color carbs = Color(0xFFF59E0B);
  static const Color fats = Color(0xFFEF4444);

  // Typography colors
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);

  // Utility overlays
  static const Color scannerScrim = Color(0xAA0F172A);
  static const Color primaryGlow = Color(0x2810B981);
}
