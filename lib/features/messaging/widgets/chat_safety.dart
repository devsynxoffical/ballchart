import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';

const Map<String, String> kReportReasons = {
  'harassment': 'Bullying or harassment',
  'hate': 'Hate',
  'sexual': 'Sexual content',
  'violence': 'Violence or threats',
  'spam': 'Spam',
  'other': 'Something else',
};

/// Asks why a message is reported. Returns the reason key.
Future<String?> pickReportReason(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text(
                'Report message',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Your academy admin sees the message and your name. The other person is not told.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.4),
              ),
            ),
            for (final entry in kReportReasons.entries)
              ListTile(
                title: Text(entry.value, style: TextStyle(color: AppColors.textPrimary)),
                onTap: () => Navigator.pop(ctx, entry.key),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

Future<bool> confirmChatAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action, style: TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  return yes == true;
}

/// Runs [work] and shows the server's reason when it fails.
Future<bool> tryChatAction(BuildContext context, Future<void> Function() work) async {
  try {
    await work();
    return true;
  } catch (e) {
    if (context.mounted) {
      final raw = e.toString().replaceFirst('Exception: ', '');
      AppMessenger.show(
        context,
        message: raw.startsWith('SERVER_ERROR') || raw.startsWith('Not Found') || raw.contains('SocketException')
            ? 'That did not work. Please try again.'
            : raw,
        kind: AppMessageKind.error,
      );
    }
    return false;
  }
}
