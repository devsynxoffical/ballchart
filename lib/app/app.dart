import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/app/theme.dart';
import 'package:ballchart/app/theme_controller.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/services/api_service.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:ballchart/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:ballchart/features/splash/view/splash_screen.dart';

import '../routes/app_routes.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _endingSession = false;

  @override
  void initState() {
    super.initState();
    ApiService.onSessionEnded = _onSessionEnded;
  }

  Future<void> _onSessionEnded() async {
    final context = _navigatorKey.currentContext;
    if (_endingSession || context == null) return;
    _endingSession = true;
    await context.read<AuthViewmodel>().logout(context);
    _endingSession = false;
    final login = _navigatorKey.currentContext;
    if (login == null || !login.mounted) return;
    AppMessenger.show(
      login,
      title: 'Signed out',
      message: 'Your password was changed or your access ended. Please sign in again.',
    );
  }

  ThemeController? _controller;
  bool? _lastDark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.read<ThemeController>();
    if (!identical(next, _controller)) {
      _controller?.removeListener(_onThemeChanged);
      _controller = next..addListener(_onThemeChanged);
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (!mounted) return;
    setState(() {});
    // Screens read colours from AppColors directly, so rebuild every element
    // after the palette swap; routes below the navigator keep their state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element el) {
        el.markNeedsBuild();
        el.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.palette;
    if (_lastDark != palette.isDark) {
      _lastDark = palette.isDark;
      SystemChrome.setSystemUIOverlayStyle(
        (palette.isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: palette.bg,
        ),
      );
    }

    return MaterialApp(
      title: 'BallChart Pro',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      theme: AppTheme.of(palette),
      themeAnimationDuration: Duration.zero,
      // Use `home` (not initialRoute '/splash') so Flutter does not also
      // push a bare '/' route that becomes the "Route not found" screen
      // sitting under the whole app and showing up on back.
      home: const SplashScreen(),
      onGenerateRoute: AppRoutes.generate,
    );
  }
}
