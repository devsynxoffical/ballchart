import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';

class InvitePlayerDialog extends StatefulWidget {
  const InvitePlayerDialog({super.key});

  @override
  State<InvitePlayerDialog> createState() => _InvitePlayerDialogState();
}

class _InvitePlayerDialogState extends State<InvitePlayerDialog> {
  String selectedTeam = 'Thunder Squad';

  final List<String> teams = [
    'Thunder Squad',
    'Rising Stars',
    'Elite Dunkers',
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Header
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.add, color: AppColors.onPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Invite Player',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: AppColors.textPrimary),
                ),
              ],
            ),

            const SizedBox(height: 6),
            Text(
              'Share team invitation link',
              style: TextStyle(color: AppColors.textMuted),
            ),

            const SizedBox(height: 20),

            /// Select Team
            Text(
              'Select Team',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),

            Column(
              children: teams.map((team) {
                final isSelected = team == selectedTeam;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedTeam = team;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: isSelected
                          ? Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            team,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            /// Invitation Link
            Text(
              'Invitation Link',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'https://ballchart.com/join/1',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),

            const SizedBox(height: 14),

            /// Copy Link
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.copy, color: AppColors.textPrimary),
                  SizedBox(width: 8),
                  Text(
                    'Copy Link',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            /// Share Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.share, color: AppColors.onPrimary),
                    SizedBox(width: 8),
                    Text(
                      'Share via...',
                      style: TextStyle(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
