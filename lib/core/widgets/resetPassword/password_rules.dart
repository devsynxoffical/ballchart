import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class PasswordRules extends StatelessWidget {
  const PasswordRules({super.key});

  Widget _rule(String text) {
    return Row(
      children: [
        Icon(Icons.close, color: AppColors.textHint, size: 16),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fg(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _rule('At least 8 characters'),
          _rule('At least one number (0-9)'),
          _rule('At least one special character (@, \$, !, %, *)'),
        ],
      ),
    );
  }
}
