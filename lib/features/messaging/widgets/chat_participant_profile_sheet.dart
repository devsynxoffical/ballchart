import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/features/messaging/widgets/messaging_avatar.dart';
import 'package:ballchart/features/player/view/player_detail_screen.dart';

/// WhatsApp-style contact sheet from chat header / avatar tap.
Future<void> showChatParticipantProfileSheet(
  BuildContext context, {
  required String name,
  required String userId,
  String? email,
  String? role,
  String? avatarUrl,
}) {
  final r = (role ?? '').toLowerCase().trim();
  final isPlayer = r == 'player';

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.fg(0.22),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              MessagingAvatar(name: name, imageUrl: avatarUrl, size: 96, fontSize: 36),
              const SizedBox(height: 16),
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (role != null && role.isNotEmpty) ...[
                const SizedBox(height: 8),
                Chip(
                  label: Text(
                    role.replaceAll('_', ' '),
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  backgroundColor: AppColors.surfaceAlt,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ],
              if (email != null && email.isNotEmpty) ...[
                const SizedBox(height: 12),
                SelectableText(
                  email,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              ],
              const SizedBox(height: 24),
              if (isPlayer)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      final p = Player(
                        id: userId,
                        name: name,
                        email: email ?? '',
                        position: '—',
                        age: 0,
                        profileImageUrl: avatarUrl,
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlayerDetailScreen(player: p, canEdit: false),
                        ),
                      );
                    },
                    child: const Text('View full profile'),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
