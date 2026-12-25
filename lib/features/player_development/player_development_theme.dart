import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

/// Shared palette for My Training, coach assign, and PDF report screens.
abstract class PlayerDevelopmentTheme {
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outlineColor => AppColors.textMuted;
}
