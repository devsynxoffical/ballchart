import 'package:flutter/material.dart';

/// One set of colour roles for the whole app. Every screen reads colours
/// through [AppColors], which resolves them against the active palette, so a
/// theme switch recolours the app without any screen knowing which mode runs.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textHint,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimary,
    required this.success,
    required this.danger,
    required this.warning,
    required this.info,
    required this.navBg,
    required this.navInactive,
    required this.shadow,
  });

  final Brightness brightness;

  /// Page background.
  final Color bg;

  /// Cards, sheets, app bars.
  final Color surface;

  /// Inputs, chips, inner panels on a card.
  final Color surfaceAlt;

  /// Elements that sit above a surface (menus, pressed tiles).
  final Color surfaceRaised;

  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textHint;

  final Color primary;
  final Color primaryPressed;
  final Color primarySoft;
  final Color onPrimary;

  final Color success;
  final Color danger;
  final Color warning;
  final Color info;

  final Color navBg;
  final Color navInactive;
  final Color shadow;

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0C0D0F),
    surface: Color(0xFF16171A),
    surfaceAlt: Color(0xFF1E2024),
    surfaceRaised: Color(0xFF25272C),
    border: Color(0xFF2A2C31),
    borderStrong: Color(0xFF3A3D43),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFFB8BAC0),
    textMuted: Color(0xFF8B8E95),
    textHint: Color(0xFF5E6168),
    primary: Color(0xFFFF6A13),
    primaryPressed: Color(0xFFE85A05),
    primarySoft: Color(0xFF2B1A0F),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF22C55E),
    danger: Color(0xFFEF4444),
    warning: Color(0xFFF59E0B),
    info: Color(0xFF3B82F6),
    navBg: Color(0xFF16171A),
    navInactive: Color(0xFF7C7F86),
    shadow: Color(0xFF000000),
  );

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F1F4),
    surfaceRaised: Color(0xFFFFFFFF),
    border: Color(0xFFE4E4E8),
    borderStrong: Color(0xFFD0D0D6),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF45454D),
    textMuted: Color(0xFF6E6E78),
    textHint: Color(0xFFA0A0AA),
    primary: Color(0xFFF26100),
    primaryPressed: Color(0xFFD95600),
    primarySoft: Color(0xFFFFEFE3),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF16A34A),
    danger: Color(0xFFDC2626),
    warning: Color(0xFFD97706),
    info: Color(0xFF2563EB),
    navBg: Color(0xFFFFFFFF),
    navInactive: Color(0xFF8A8A94),
    shadow: Color(0xFF1B1B22),
  );
}

/// BallChart design tokens. Values follow the active [AppPalette]; the theme
/// controller calls [AppColors.apply] to switch palettes.
class AppColors {
  AppColors._();

  static AppPalette _p = AppPalette.dark;

  static AppPalette get palette => _p;
  static bool get isDark => _p.isDark;

  static void apply(AppPalette palette) => _p = palette;

  // Core roles
  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get surfaceAlt => _p.surfaceAlt;
  static Color get surfaceRaised => _p.surfaceRaised;
  static Color get border => _p.border;
  static Color get borderStrong => _p.borderStrong;

  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get textMuted => _p.textMuted;
  static Color get textHint => _p.textHint;

  static Color get primary => _p.primary;
  static Color get primaryDark => _p.primaryPressed;
  static Color get primarySoft => _p.primarySoft;
  static Color get onPrimary => _p.onPrimary;

  static Color get success => _p.success;
  static Color get danger => _p.danger;
  static Color get warning => _p.warning;
  static Color get info => _p.info;

  static Color get navBg => _p.navBg;
  static Color get navInactive => _p.navInactive;
  static Color get shadow => _p.shadow;

  /// Soft elevation on light; dark surfaces separate by tone and border only.
  static Color get cardShadow => isDark
      ? const Color(0x00000000)
      : _p.shadow.withValues(alpha: 0.05);

  /// Foreground colour at a given strength, for hairlines and overlays that
  /// used to be hard-coded as translucent white.
  static Color fg(double alpha) => _p.textPrimary.withValues(alpha: alpha);

  // Fixed colours that do not change with the theme.
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Legacy names, kept so older call sites keep compiling.
  static Color get orange => primary;
  static Color get yellow => primary;
  static Color get goldenOrange => primary;
  static Color get blue => info;
  static Color get green => success;
  static Color get canvas => bg;
  static Color get surfaceSubtle => surfaceAlt;
  static Color get carbon => surface;
  static Color get carbonSurface => surfaceAlt;
  static Color get darkBackground => bg;
  static Color get inkPrimary => textPrimary;
  static Color get inkSecondary => textSecondary;
  static Color get inkMuted => textMuted;
  static Color get fieldBackground => surfaceAlt;
  static Color get divider => border;
}
