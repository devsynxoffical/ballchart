import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

import '../../../constants/colors.dart';

class RoleBadge extends StatelessWidget {
  final String role;

  const RoleBadge(this.role);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        role,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.yellow,
        ),
      ),
    );
  }
}
