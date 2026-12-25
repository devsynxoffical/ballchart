import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class BattleHeader extends StatelessWidget {
  const BattleHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Training Battle',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Complete tasks to earn points and climb the ranks',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
