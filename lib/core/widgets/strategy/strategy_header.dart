import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

import '../../constants/colors.dart';

class StrategyHeader extends StatelessWidget {
  const StrategyHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Strategy Board',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Game plans and tactical breakdowns',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
        const Spacer(),
        CircleAvatar(
          backgroundColor: AppColors.yellow,
          child: Icon(Icons.add, color: AppColors.onPrimary),
        ),
      ],
    );
  }
}
