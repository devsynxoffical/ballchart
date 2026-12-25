import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class CardFooter extends StatelessWidget {
  final int likes;
  final int comments;

  const CardFooter(this.likes, this.comments);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.favorite_border, color: AppColors.textHint),
          const SizedBox(width: 6),
          Text('$likes', style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(width: 16),
          Icon(Icons.comment, color: AppColors.textHint),
          const SizedBox(width: 6),
          Text('$comments', style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
