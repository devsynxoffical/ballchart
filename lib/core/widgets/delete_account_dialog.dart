import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';

import '../repositories/profile_repository.dart';
import '../../features/auth/viewmodel/auth_viewmodel.dart';
import '../../features/profile/viewmodel/profile_viewmodel.dart';

const String kDeleteAccountConfirmPhrase = 'Delete my account';

String _whatIsDeleted(String role) {
  if (role == 'admin') {
    return 'This deletes your whole academy for good: your account, every coach and player account, '
        'all teams, games, plays, trainings, ratings, reports, chats, photos and files. '
        'Nobody in your academy can sign in after this.';
  }
  if (role == 'player') {
    return 'This deletes your account for good: your profile, photos, measurements, stats, ratings, '
        'trainings, reports and every chat message you sent. One-to-one chats are removed for both sides.';
  }
  return 'This deletes your account for good: your profile, photo and every chat message you sent. '
      'One-to-one chats are removed for both sides. Games, plays and player ratings you made stay with the academy.';
}

/// Google Play–style account deletion: user must type the confirmation phrase.
Future<void> showDeleteAccountDialog(BuildContext context) async {
  final phraseCtrl = TextEditingController();
  final profileRepo = ProfileRepository();
  final hostContext = context;
  final role = context.read<ProfileViewmodel>().user?.role ?? '';

  await showDialog<void>(
    context: hostContext,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setLocal) {
          final match = phraseCtrl.text.trim() == kDeleteAccountConfirmPhrase;
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text('Delete account', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _whatIsDeleted(role),
                    style: TextStyle(color: AppColors.textSecondary, height: 1.4, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Type the phrase below exactly to confirm:',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    kDeleteAccountConfirmPhrase,
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, letterSpacing: 0),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phraseCtrl,
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: kDeleteAccountConfirmPhrase,),
                    onChanged: (_) => setLocal(() {}),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
              ),
              TextButton(
                onPressed: !match
                    ? null
                    : () async {
                        Navigator.pop(dialogContext);
                        if (!hostContext.mounted) return;
                        showDialog<void>(
                          context: hostContext,
                          barrierDismissible: false,
                          builder: (_) => Center(
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: CircularProgressIndicator(color: AppColors.primary),
                            ),
                          ),
                        );
                        try {
                          await profileRepo.deleteMyAccount();
                          if (!hostContext.mounted) return;
                          Navigator.of(hostContext, rootNavigator: true).pop();
                          await hostContext.read<AuthViewmodel>().logout(hostContext);
                          if (!hostContext.mounted) return;
                          AppMessenger.showSnackBar(hostContext, 
                            const SnackBar(content: Text('Your account has been deleted.')),
                          );
                        } catch (e) {
                          if (!hostContext.mounted) return;
                          Navigator.of(hostContext, rootNavigator: true).pop();
                          AppMessenger.showSnackBar(hostContext, 
                            SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: AppColors.danger),
                          );
                        }
                      },
                child: Text('Delete forever', style: TextStyle(color: match ? AppColors.danger : AppColors.fg(0.22))),
              ),
            ],
          );
        },
      );
    },
  );

  phraseCtrl.dispose();
}
