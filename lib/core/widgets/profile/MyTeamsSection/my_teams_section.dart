import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class MyTeamsSection extends StatelessWidget {
  final List<String>? teams;
  const MyTeamsSection({super.key, this.teams});

  @override
  Widget build(BuildContext context) {
    if (teams == null || teams!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('My Teams',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        ...teams!.map((team) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _TeamTile(name: team, members: 'Active Squad'),
        )),
      ],
    );
  }
}

class _TeamTile extends StatelessWidget {
  final String name;
  final String members;

  const _TeamTile({required this.name, required this.members});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fg(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Icon(Icons.star, color: AppColors.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  members,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Active',
              style: TextStyle(color: AppColors.success, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
