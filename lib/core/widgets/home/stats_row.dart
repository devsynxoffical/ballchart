import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import '../../models/user_model.dart';

class StatsRow extends StatelessWidget {
  final UserModel user;
  const StatsRow({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final stats = user.stats;
    return Row(
      children: [
        Expanded(child: _StatCard(value: stats['matchesPlayed'].toString(), label: 'Matches', color: AppColors.primary)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(value: stats['wins'].toString(), label: 'Wins', color: AppColors.info)),
        const SizedBox(width: 12),
        Expanded(child: _StatCard(value: stats['points'].toString(), label: 'Points', color: AppColors.success)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _StatCard({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.fg(0.08)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
