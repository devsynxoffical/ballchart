import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class SelectableGoalTile extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const SelectableGoalTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.info.withOpacity(0.15) : AppColors.fg(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.info : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? AppColors.info : AppColors.textMuted,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                color: selected ? AppColors.info : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
