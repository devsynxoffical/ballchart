import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:ballchart/core/constants/colors.dart';

/// Holds the user's appearance choice (dark, light or follow the system),
/// keeps [AppColors] on the matching palette and remembers the choice.
class ThemeController extends ChangeNotifier with WidgetsBindingObserver {
  ThemeController() {
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  static const _storageKey = 'bc_theme_mode';
  static const _storage = FlutterSecureStorage();

  ThemeMode _mode = ThemeMode.dark;

  ThemeMode get mode => _mode;
  bool get isDark => AppColors.isDark;

  /// Reads the saved choice. Call once before the first frame.
  Future<void> load() async {
    try {
      final saved = await _storage.read(key: _storageKey);
      _mode = switch (saved) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
    } catch (_) {
      _mode = ThemeMode.dark;
    }
    _sync();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    _sync();
    notifyListeners();
    try {
      await _storage.write(key: _storageKey, value: mode.name);
    } catch (_) {
      // Not saved; the choice still applies for this session.
    }
  }

  void toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);

  @override
  void didChangePlatformBrightness() {
    if (_mode != ThemeMode.system) return;
    _sync();
    notifyListeners();
  }

  void _sync() {
    final dark = switch (_mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        SchedulerBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    AppColors.apply(dark ? AppPalette.dark : AppPalette.light);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
