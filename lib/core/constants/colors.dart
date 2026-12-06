import 'package:flutter/material.dart';

/// BallChart Pro — Editorial Light & Carbon Pro Design System
class AppColors {
  AppColors._();

  // Brand Accents
  static const Color primary = Color(0xFFFF5A00); // Sunset Orange
  static const Color primaryDark = Color(0xFFD94800);
  static const Color primarySoft = Color(0xFFFFF1E8);
  static const Color orange = primary;
  static const Color yellow = primary; // legacy alias
  static const Color goldenOrange = Color(0xFFFF9F1C);
  static const Color blue = Color(0xFF2563EB);
  static const Color green = Color(0xFF059669);

  // Editorial Light Surfaces
  static const Color canvas = Color(0xFFF5F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFEEF0F4);
  static const Color border = Color(0xFFE5E7EB);

  // Carbon Pro Ink & Contrast Surfaces
  static const Color carbon = Color(0xFF111827);
  static const Color carbonSurface = Color(0xFF1F2937);
  static const Color darkBackground = Color(0xFF0F172A);

  // Neutrals
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Typography
  static const Color inkPrimary = Color(0xFF111827);
  static const Color inkSecondary = Color(0xFF4B5563);
  static const Color inkMuted = Color(0xFF6B7280);

  // Legacy dark-screen aliases (kept for compatibility with unmigrated subviews)
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const Color textHint = Colors.white38;
  static const Color fieldBackground = Colors.white10;
  static const Color divider = Colors.white12;
}
