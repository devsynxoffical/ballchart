// app/app_routes.dart
import 'package:flutter/material.dart';
import 'package:ballchart/features/AppNavigator/app_navigator.dart';
import 'package:ballchart/features/auth/completeyourprofile/coach/view/profile_coach_screen.dart';
import 'package:ballchart/features/auth/forgotpassword/view/forgot_password_screen.dart';
import 'package:ballchart/features/auth/view/auth_screen.dart';
import 'package:ballchart/features/auth/view/new_password_screen.dart';
import 'package:ballchart/features/auth/view/registration_success_screen.dart';
import 'package:ballchart/features/court_timer/view/court_timer_screen.dart';
import 'package:ballchart/features/login/view/login_screen.dart';
import 'package:ballchart/features/management/view/academy_dashboard_screen.dart';
import 'package:ballchart/features/onboarding/view/onboarding_screen.dart';
import 'package:ballchart/features/splash/view/splash_screen.dart';

import '../features/auth/completeyourprofile/player/view/profile_player_screen.dart';

class AppRoutes {
  static Route<dynamic> generate(RouteSettings settings) {
    final role = settings.arguments is String ? settings.arguments as String : 'coach';
    switch (settings.name) {
      case '/':
      case '/splash':
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case '/onboarding':
        return MaterialPageRoute(builder: (_) => const OnboardingScreen());
      case '/court_timer':
        return MaterialPageRoute(
            builder: (_) => const CourtTimerScreen(showAppBar: true));
      case '/auth':
        return MaterialPageRoute(builder: (_) => AuthScreen(initialRole: role));
      case '/login':
        return MaterialPageRoute(builder: (_) => LoginScreen(role: role));
      case '/mainApp':
        if (role == 'admin') {
          return MaterialPageRoute(builder: (_) => const AcademyDashboardScreen());
        }
        return MaterialPageRoute(builder: (_) => AppNavigator(role: role));
      case '/forgotpassword_enter_email':
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      case '/new_password':
        return MaterialPageRoute(builder: (_) => const NewPasswordScreen());
      case '/registration_success':
        return MaterialPageRoute(builder: (_) => RegistrationSuccessScreen(role: role));
      case '/profilecomplete_coach':
        return MaterialPageRoute(builder: (_) => CompleteProfileScreenCoach());
      case '/profilecomplete_player':
        return MaterialPageRoute(builder: (_) => CompleteProfilePlayerScreen());
      case '/academyDashboard':
        return MaterialPageRoute(builder: (_) => const AcademyDashboardScreen());

      default:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
    }
  }
}
