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
              // Top Editorial Tag
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sports_basketball_rounded,
                            size: 14, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text(
                          'COACHING SUITE',
                          style: TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'v2.0',
                    style: TextStyle(
                      color: AppColors.inkMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Center Brand Emblem Card
              Container(
                width: 108,
                height: 108,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.border, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.carbon.withValues(alpha: 0.08),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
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
                  const Text(
                    'BallChart',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'PRO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Basketball Playbooks, Timers & Academy Operations',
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
                child: const SizedBox(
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
              const Text(
                'DEVSYNX SPORTS TECHNOLOGY',
                style: TextStyle(
                  color: AppColors.inkMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
