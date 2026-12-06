import 'package:flutter/material.dart';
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
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        automaticallyImplyLeading: false,
        toolbarHeight: 70,
        titleSpacing: 16,
        title: _buildEditorialHeader(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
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
      bottomNavigationBar: _buildCarbonPillNav(),
    );
  }

  Widget _buildEditorialHeader() {
    final user = context.watch<ProfileViewmodel>().user;
    final name = user?.username ?? 'Player';
    final role = user?.role ?? 'player';
    final academyName = (user?.academyName ?? user?.teamName)?.trim() ?? '';
    final displayName = name.trim().isEmpty ? 'Player' : name.split(' ').first;
    final picRaw = user is UserModel ? user.profileImageUrl : null;
    final picUrl = (picRaw != null && picRaw.trim().isNotEmpty)
        ? ApiService.resolveMediaUrl(picRaw)
        : '';
    final hasPhoto = picUrl.isNotEmpty &&
        (picUrl.startsWith('http://') || picUrl.startsWith('https://'));

    return Row(
      children: [
        if (hasPhoto) ...[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.network(
              picUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                displayName,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.inkPrimary,
                  letterSpacing: -0.4,
                  height: 1.15,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      role.toUpperCase().replaceAll('_', ' '),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (academyName.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        academyName,
                        style: const TextStyle(
                          color: AppColors.inkMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const MessagesIconButton(iconColor: AppColors.inkPrimary),
        const NotificationBellButton(iconColor: AppColors.inkPrimary),
      ],
    );
  }

  Widget _buildCarbonPillNav() {
    return Container(
      color: AppColors.canvas,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.carbon,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: AppColors.carbon.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
                _buildNavItem(1, Icons.timer_outlined, Icons.timer_rounded, 'Clock'),
                _buildNavItem(2, Icons.sports_basketball_outlined, Icons.sports_basketball_rounded, 'Games'),
                _buildNavItem(3, Icons.draw_outlined, Icons.draw_rounded, 'Plays'),
                _buildNavItem(4, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, IconData activeIcon, String label) {
    final isActive = _currentTab == index;

    return GestureDetector(
      onTap: () {
        setState(() => _currentTab = index);
        if (index == 0) {
          _playerStatsTabKey.currentState?.refreshTrainingSummary();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
            horizontal: isActive ? 13 : 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.55),
              size: 20,
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
