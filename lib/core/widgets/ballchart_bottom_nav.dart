import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

import '../constants/colors.dart';

class BallChartBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final String role;

  const BallChartBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.role,
  });

  // Define colors based on role and tab index
  Color _getColorForIndex(int index) {
    if (role == 'head_coach') {
      switch (index) {
        case 0: return AppColors.yellow; // Home
        case 1: return AppColors.info; // Manage
        case 2: return AppColors.info; // Battle
        case 3: return AppColors.yellow; // Strategy
        case 4: return const Color(0xFF8B5CF6); // Profile
        default: return AppColors.yellow;
      }
    } else {
      switch (index) {
        case 0: return AppColors.yellow; 
        case 1: return AppColors.info;
        case 2: return AppColors.yellow; 
        case 3: return const Color(0xFF8B5CF6);
        default: return AppColors.yellow;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isHC = role == 'head_coach';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: AppColors.cardShadow, blurRadius: 12),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.home,
              label: 'Home',
              isActive: currentIndex == 0,
              activeColor: _getColorForIndex(0),
              onTap: () => onTap(0),
            ),
            if (isHC)
              _NavItem(
                icon: Icons.admin_panel_settings_rounded,
                label: 'Manage',
                isActive: currentIndex == 1,
                activeColor: _getColorForIndex(1),
                onTap: () => onTap(1),
              ),
            _NavItem(
              icon: Icons.flash_on,
              label: 'Game',
              isActive: isHC ? currentIndex == 2 : currentIndex == 1,
              activeColor: isHC ? _getColorForIndex(2) : _getColorForIndex(1),
              onTap: () => onTap(isHC ? 2 : 1),
            ),
            _NavItem(
              icon: Icons.analytics,
              label: 'Strategy',
              isActive: isHC ? currentIndex == 3 : currentIndex == 2,
              activeColor: isHC ? _getColorForIndex(3) : _getColorForIndex(2),
              onTap: () => onTap(isHC ? 3 : 2),
            ),
            _NavItem(
              icon: Icons.person,
              label: 'Profile',
              isActive: isHC ? currentIndex == 4 : currentIndex == 3,
              activeColor: isHC ? _getColorForIndex(4) : _getColorForIndex(3),
              onTap: () => onTap(isHC ? 4 : 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isActive ? activeColor : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: isActive ? AppColors.onPrimary : AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isActive ? activeColor : AppColors.textHint,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
