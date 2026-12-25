import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class RankProgressCard extends StatelessWidget {
  const RankProgressCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6D28D9), AppColors.bg],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'All-Star',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            'Keep pushing to reach Captain!',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: 375 / 485,
            backgroundColor: AppColors.fg(0.22),
            valueColor:
            const AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
          ),
          const SizedBox(height: 6),
          Text(
            '375 / 485 pts',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
