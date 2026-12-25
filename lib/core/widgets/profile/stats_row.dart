import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class StatsRow extends StatelessWidget {
  const StatsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        _StatCard(title: 'Points', value: '375'),
        SizedBox(width: 12),
        _StatCard(title: 'Tasks Done', value: '28'),
        SizedBox(width: 12),
        _StatCard(title: 'Streak Days', value: '12'),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.fg(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 18)),
            const SizedBox(height: 4),
            Text(title,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
