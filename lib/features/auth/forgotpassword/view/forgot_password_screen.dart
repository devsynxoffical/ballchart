import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/widgets/app_ui.dart';

/// The backend has no email reset. An academy admin can set a new password for
/// staff and players, so this screen says exactly that.
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  Widget _step(IconData icon, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(body, style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(
              'Forgot your password?',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your academy manages your account, so they can get you back in.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.45),
            ),
            const SizedBox(height: 28),
            _step(
              Icons.groups_rounded,
              'Coaches and players',
              'Ask your academy admin to set a new password for you. Sign in with it, then change it in Profile.',
            ),
            _step(
              Icons.admin_panel_settings_rounded,
              'Academy admins',
              'Contact BallChart through ballchart.com from the email address on your account.',
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      ),
    );
  }
}
