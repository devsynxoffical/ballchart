import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class ResetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color bgColor;

  const ResetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.bgColor
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.person, color: AppColors.textPrimary, size: 30),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            color: AppColors.textPrimary.withOpacity(0.7),
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
