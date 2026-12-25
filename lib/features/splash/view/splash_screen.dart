import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/constants/colors.dart';
import '../../../routes/routes_names.dart';
import '../../auth/viewmodel/auth_viewmodel.dart';
import '../../profile/viewmodel/profile_viewmodel.dart';
import '../../management/viewmodel/academy_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 1600));

    if (!mounted) return;

    final authVm = Provider.of<AuthViewmodel>(context, listen: false);
    final profileVm = Provider.of<ProfileViewmodel>(context, listen: false);

    bool isLoggedIn = await authVm.checkSession();

    if (isLoggedIn) {
      await profileVm.loadProfile(forceRefresh: true);
      final user = profileVm.user;

      if (user != null) {
        if (!mounted) return;
        Provider.of<AcademyProvider>(context, listen: false)
            .setCurrentUser(user);

        if (user.role == 'admin') {
          Navigator.pushNamedAndRemoveUntil(
              context, RouteNames.academyDashboard, (route) => false);
        } else if (user.profileCompleted) {
          Navigator.pushNamedAndRemoveUntil(
              context, RouteNames.mainApp, (route) => false,
              arguments: user.role);
        } else {
          if (user.role == 'coach' ||
              user.role == 'assistant_coach' ||
              user.role == 'head_coach') {
            Navigator.pushNamedAndRemoveUntil(
                context, RouteNames.profilecomplete_coach, (route) => false);
          } else {
            Navigator.pushNamedAndRemoveUntil(
                context, RouteNames.profilecomplete_player, (route) => false);
          }
        }
        return;
      }
    }

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      RouteNames.onboarding,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),

              // Center Brand Emblem Card
              Container(
                width: 108,
                height: 108,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border, width: 1.5),
                  boxShadow: [
                                      ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'basketball_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'BallChart',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Playbooks, practice and teams in one place',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.inkMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const Spacer(),

              // Subtle Loading Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 140,
                  height: 4,
                  child: LinearProgressIndicator(
                    backgroundColor: AppColors.border,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Devsynx sports technology',
                style: TextStyle(
                  color: AppColors.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
