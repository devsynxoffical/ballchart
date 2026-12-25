import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';

import '../repositories/profile_repository.dart';
import '../../features/auth/viewmodel/auth_viewmodel.dart';

const String kDeleteAccountConfirmPhrase = 'Delete my account';

/// Google Play–style account deletion: user must type the confirmation phrase.
Future<void> showDeleteAccountDialog(BuildContext context) async {
  final phraseCtrl = TextEditingController();
  final profileRepo = ProfileRepository();
  final hostContext = context;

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
                    'This permanently deletes your BallChart account and related data you are allowed to remove from this app. For academy admins, teams and roster data under your academy may also be removed.',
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
                      hintText: kDeleteAccountConfirmPhrase,
                      hintStyle: TextStyle(color: AppColors.textPrimary.withValues(alpha: 0.25)),
                      filled: true,
                      fillColor: AppColors.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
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
