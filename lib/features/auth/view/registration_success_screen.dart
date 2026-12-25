import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import '../../../routes/routes_names.dart';
import 'academy_setup_guide_sheet.dart';

class RegistrationSuccessScreen extends StatelessWidget {
  final String role;
  const RegistrationSuccessScreen({super.key, required this.role});

  // BallChart Design Colors
  static Color get bgColor => AppColors.bg;
  static Color get cardColor => AppColors.surface; // slate-800

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      child: Icon(Icons.check_rounded, color: AppColors.onPrimary, size: 48),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Your academy is ready',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sign in with the email and password you just chose, then add your first team.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 16, height: 1.45),
                  ),
                  const SizedBox(height: 36),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        RouteNames.login,
                        (route) => false,
                        arguments: role,
                      );
                    },
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => showAcademySetupGuide(context),
                    child: const Text('See the setup guide'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
