import 'package:flutter/material.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/services/api_service.dart';
import 'package:ballchart/core/widgets/inbox_header_icons.dart';
import 'package:ballchart/features/court_timer/view/court_timer_screen.dart';
import 'package:ballchart/features/inbox/viewmodel/inbox_viewmodel.dart';
import '../../../profile/viewmodel/profile_viewmodel.dart';
import '../../../battle/view/battle_screen.dart';
import '../../../strategy/view/enhanced_strategy_screen.dart';
import '../../../profile/view/profile_screen.dart';
import 'widgets/teams_tab.dart';

class CoachHomeScreen extends StatefulWidget {
  const CoachHomeScreen({super.key});

  @override
  State<CoachHomeScreen> createState() => CoachHomeScreenState();
}

class CoachHomeScreenState extends State<CoachHomeScreen> {
  int _currentTab = 0;

  bool handleSystemBack() {
    if (_currentTab != 0) {
      setState(() => _currentTab = 0);
      return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<InboxViewModel>().start();
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ProfileViewmodel>();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _buildHeader(),
      body: IndexedStack(
        index: _currentTab,
        children: [
          const TeamsTab(),
          const CourtTimerScreen(),
          BattleScreen(),
          EnhancedStrategyScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _buildNav(),
    );
  }

  PreferredSizeWidget _buildHeader() {
    final user = context.watch<ProfileViewmodel>().user;
    final name = (user?.username ?? '').trim();
    final academy = (user?.academyName ?? user?.teamName ?? '').trim();
    final role = (user?.role ?? 'coach').displayCase;
    return AppShellHeader(
      title: name.isEmpty ? 'Coach' : name.displayCase,
      subtitle: academy.isEmpty ? role : '$role at $academy',
      imageUrl: user?.profileImageUrl,
    );
  }

  Widget _buildNav() {
    return AppNavBar(
      currentIndex: _currentTab,
      onSelected: (index) {
        setState(() => _currentTab = index);
      },
      destinations: const [
        AppNavDestination(Icons.groups_outlined, Icons.groups_rounded, 'Teams'),
        AppNavDestination(Icons.timer_outlined, Icons.timer_rounded, 'Clock'),
        AppNavDestination(Icons.sports_basketball_outlined, Icons.sports_basketball_rounded, 'Games'),
        AppNavDestination(Icons.menu_book_outlined, Icons.menu_book_rounded, 'Playbook'),
        AppNavDestination(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
      ],
    );
  }
}
