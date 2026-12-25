import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:url_launcher/url_launcher.dart';

/// Public legal documents on [ballchart.com](https://ballchart.com).
abstract final class AppLegalUrls {
  static Uri get privacyPolicy => Uri.parse('https://ballchart.com/privacy-policy');
  static Uri get termsOfService => Uri.parse('https://ballchart.com/terms-of-service');

  static Future<void> openPrivacy(BuildContext context) => _open(context, privacyPolicy);
  static Future<void> openTerms(BuildContext context) => _open(context, termsOfService);

  /// Until a support mailbox is confirmed, help runs through the website.
  static Uri get support => Uri.parse('https://ballchart.com');

  static Future<void> contactSupport(BuildContext context) => _open(context, support);

  static Future<void> _open(BuildContext context, Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        AppMessenger.showSnackBar(
          context,
          const SnackBar(content: Text('Could not open the link. Check your browser or connection.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppMessenger.showSnackBar(
          context,
          const SnackBar(content: Text('Could not open the link.')),
        );
      }
    }
  }

  /// Compact row for login / profile footers.
  static Widget inlineTextButtons(BuildContext context) {
    final style = TextStyle(
      color: AppColors.textPrimary.withValues(alpha: 0.55),
      fontSize: 12,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.textHint,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        TextButton(
          onPressed: () => openPrivacy(context),
          child: Text('Privacy Policy', style: style),
        ),
        Text('|', style: TextStyle(color: AppColors.textPrimary.withValues(alpha: 0.25), fontSize: 12)),
        TextButton(
          onPressed: () => openTerms(context),
          child: Text('Terms of Service', style: style),
        ),
        Text('|', style: TextStyle(color: AppColors.textPrimary.withValues(alpha: 0.25), fontSize: 12)),
        TextButton(
          onPressed: () => contactSupport(context),
          child: Text('Support', style: style),
        ),
      ],
    );
  }
}
