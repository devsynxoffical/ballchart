import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/widgets/strategy/card/strategy_card.dart';

class MediaPreview extends StatelessWidget {
  final StrategyMedia type;

  const MediaPreview(this.type);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.fg(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: type == StrategyMedia.video
            ? Icon(Icons.play_circle_fill,
            size: 60, color: AppColors.danger)
            : Icon(Icons.sports_basketball,
            size: 50, color: AppColors.primary),
      ),
    );
  }
}
