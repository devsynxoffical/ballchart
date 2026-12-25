import 'package:flutter/material.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/models/user_model.dart';
import 'package:ballchart/core/services/api_service.dart';
import 'package:ballchart/core/widgets/inbox_header_icons.dart';
import 'package:ballchart/features/court_timer/view/court_timer_screen.dart';
import 'package:ballchart/features/inbox/viewmodel/inbox_viewmodel.dart';
import '../../profile/viewmodel/profile_viewmodel.dart';
import '../../battle/view/battle_screen.dart';
import '../../strategy/view/strategy_screen.dart';
import '../../profile/view/profile_screen.dart';
import '../widgets/player_stats_tab.dart';

class PlayerHomeScreen extends StatefulWidget {
  const PlayerHomeScreen({super.key});

  @override
  State<PlayerHomeScreen> createState() => PlayerHomeScreenState();
}

class PlayerHomeScreenState extends State<PlayerHomeScreen> {
  int _currentTab = 0;
  final GlobalKey<PlayerStatsTabState> _playerStatsTabKey =
      GlobalKey<PlayerStatsTabState>();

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
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _buildHeader(),
      body: IndexedStack(
        index: _currentTab,
        children: [
          PlayerStatsTab(key: _playerStatsTabKey),
          const CourtTimerScreen(),
          const BattleScreen(),
          const StrategyScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _buildNav(),
    );
  }

  PreferredSizeWidget _buildHeader() {
    final user = context.watch<ProfileViewmodel>().user;
    final name = (user?.username ?? '').trim();
    final academy = (user?.academyName ?? user?.teamName ?? '').trim();
    final role = (user?.role ?? 'player').displayCase;
    return AppShellHeader(
      title: name.isEmpty ? 'Player' : name.displayCase,
      subtitle: academy.isEmpty ? role : '$role at $academy',
      imageUrl: user?.profileImageUrl,
    );
  }

  Widget _buildNav() {
    return AppNavBar(
      currentIndex: _currentTab,
      onSelected: (index) {
        setState(() => _currentTab = index);
        if (index == 0) {
          _playerStatsTabKey.currentState?.refreshTrainingSummary();
        }
      },
      destinations: const [
        AppNavDestination(Icons.home_outlined, Icons.home_rounded, 'Home'),
        AppNavDestination(Icons.timer_outlined, Icons.timer_rounded, 'Clock'),
        AppNavDestination(Icons.sports_basketball_outlined, Icons.sports_basketball_rounded, 'Games'),
        AppNavDestination(Icons.menu_book_outlined, Icons.menu_book_rounded, 'Playbook'),
        AppNavDestination(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
      ],
    );
  }
}
