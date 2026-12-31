import 'package:fivecourt/core/constants/brand.dart';
import 'package:flutter/material.dart';
import 'package:fivecourt/core/constants/colors.dart';
import 'package:fivecourt/core/utils/app_messenger.dart';
import 'package:url_launcher/url_launcher.dart';

/// Public legal documents on the website in [Brand].
abstract final class AppLegalUrls {
  static Uri get privacyPolicy => Uri.parse('${Brand.website}/privacy-policy');
  static Uri get termsOfService => Uri.parse('${Brand.website}/terms-of-service');

  static Future<void> openPrivacy(BuildContext context) => _open(context, privacyPolicy);
  static Future<void> openTerms(BuildContext context) => _open(context, termsOfService);

  /// Help and the support address are on this page of the website.
  static Uri get support => Uri.parse('${Brand.website}/support');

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
