import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class TasksHeader extends StatelessWidget {
  const TasksHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          "Today's Tasks",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Spacer(),
        Text(
          '0/5 completed',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
