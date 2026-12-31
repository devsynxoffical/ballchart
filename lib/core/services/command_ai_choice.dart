import 'package:fivecourt/core/constants/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fivecourt/core/constants/colors.dart';

/// Whether a coach lets Google read the text of their play commands. Nothing is
/// sent before they answer, and they can change it in Profile.
class CommandAiChoice {
  CommandAiChoice._();

  static const _storage = FlutterSecureStorage();
  static String _key(String userId) => 'bc_command_ai_$userId';

  /// True for Google, false for this device, null when never asked.
  static Future<bool?> read(String userId) async {
    try {
      final saved = await _storage.read(key: _key(userId));
      return saved == null ? null : saved == 'google';
    } catch (_) {
      return null;
    }
  }

  static Future<bool?> ask(BuildContext context, String userId) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Use Google AI for commands?'),
        content: SingleChildScrollView(
          child: Text(
            '${Brand.name} can send the text of your play commands to Google (Gemini) to understand whole sentences. '
            'Your voice recording and your name are not sent. Leave out names of players.\n\n'
            'Without it, commands are read on this device. Short ones like "P1 pass P2" work best then. '
            'You can change this in Profile.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Only on this device'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Use Google AI'),
          ),
        ],
      ),
    );
    if (answer != null) {
      try {
        await _storage.write(key: _key(userId), value: answer ? 'google' : 'device');
      } catch (_) {
        // Not saved; the question comes back next time.
      }
    }
    return answer;
  }
}
