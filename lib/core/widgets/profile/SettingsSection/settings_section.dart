import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:provider/provider.dart';
import '../../../../features/auth/viewmodel/auth_viewmodel.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        _SettingsTile(icon: Icons.notifications, title: 'Notifications'),
        SizedBox(height: 10),
        _SettingsTile(icon: Icons.lock, title: 'Privacy'),
        SizedBox(height: 14),
        _SignOutButton(),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SettingsTile({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fg(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.textHint),
        ],
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewmodel>(
      builder: (context, authVm, child) {
        return GestureDetector(
          onTap: () => authVm.logout(context),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.danger),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                'Sign Out',
                style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        );
      },
    );
  }
}
