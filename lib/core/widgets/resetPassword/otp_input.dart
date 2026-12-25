import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class OtpInput extends StatelessWidget {
  final int length;

  const OtpInput({super.key, this.length = 6});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        length,
            (index) => Container(
          width: 48,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.fg(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 18),
          ),
        ),
      ),
    );
  }
}
