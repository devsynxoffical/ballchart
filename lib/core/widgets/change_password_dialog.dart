import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/repositories/profile_repository.dart';
import 'package:ballchart/core/utils/app_messenger.dart';

Future<void> showChangePasswordDialog(BuildContext context) async {
  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  var obscureOld = true;
  var obscureNew = true;
  var obscureConfirm = true;
  var saving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        Future<void> submit() async {
          final oldPw = oldCtrl.text;
          final newPw = newCtrl.text.trim();
          final confirm = confirmCtrl.text.trim();
          if (oldPw.isEmpty || newPw.isEmpty || confirm.isEmpty) {
            AppMessenger.show(ctx, message: 'Fill all password fields', kind: AppMessageKind.warning);
            return;
          }
          if (newPw.length < 6) {
            AppMessenger.show(ctx, message: 'New password must be at least 6 characters', kind: AppMessageKind.warning);
            return;
          }
          if (newPw != confirm) {
            AppMessenger.show(ctx, message: 'New passwords do not match', kind: AppMessageKind.warning);
            return;
          }
          setDialogState(() => saving = true);
          try {
            await ProfileRepository().changePassword(oldPassword: oldPw, newPassword: newPw);
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            if (!context.mounted) return;
            AppMessenger.show(
              context,
              message: 'Password changed. Other devices have been signed out.',
              kind: AppMessageKind.success,
            );
          } catch (e) {
            if (ctx.mounted) {
              setDialogState(() => saving = false);
              AppMessenger.show(
                ctx,
                message: e.toString().replaceAll('Exception: ', ''),
                kind: AppMessageKind.error,
              );
            }
          }
        }

        Widget field({
          required String label,
          required TextEditingController controller,
          required bool obscure,
          required VoidCallback onToggle,
        }) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                obscureText: obscure,
                style: TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  suffixIcon: IconButton(
                    icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted, size: 18),
                    onPressed: onToggle,
                  ),),
              ),
            ],
          );
        }

        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Change password', style: TextStyle(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                field(
                  label: 'Current password',
                  controller: oldCtrl,
                  obscure: obscureOld,
                  onToggle: () => setDialogState(() => obscureOld = !obscureOld),
                ),
                const SizedBox(height: 16),
                field(
                  label: 'New password',
                  controller: newCtrl,
                  obscure: obscureNew,
                  onToggle: () => setDialogState(() => obscureNew = !obscureNew),
                ),
                const SizedBox(height: 16),
                field(
                  label: 'Confirm new password',
                  controller: confirmCtrl,
                  obscure: obscureConfirm,
                  onToggle: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: saving ? null : submit,
              child: saving
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
                  : Text('Update'),),
          ],
        );
      },
    ),
  );

  oldCtrl.dispose();
  newCtrl.dispose();
  confirmCtrl.dispose();
}
