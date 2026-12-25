import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/features/auth/forgotpassword/viewmodel/otp_viewmodel.dart';

class EnterOtpScreen extends StatelessWidget {
  final String role;
  const EnterOtpScreen({super.key, required this.role});

  // BallChart Design Colors
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get fieldBgColor => AppColors.surfaceAlt; 
  static Color get fieldBorderColor => AppColors.border;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Background ambient light
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.03),
                boxShadow: [
                  BoxShadow(color: AppColors.cardShadow, blurRadius: 150, spreadRadius: 80),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 32),
                  
                  // Logo Container
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.mark_email_read_rounded,
                      color: bgColor,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 32),

                  Text(
                    'Verify Code',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'We\'ve sent a 6-digit verification code to your email address. Please enter it below to proceed.',
                    style: TextStyle(
                      color: AppColors.textPrimary.withOpacity(0.7),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // OTP Input Placeholder (Since OtpInput is a separate widget, we preserve the layout logic)
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(6, (index) => _buildOtpSquare()),
                    ),
                  ),
                  const SizedBox(height: 48),

                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: bgColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 8,
                        shadowColor: primaryColor.withOpacity(0.5),
                      ),
                      onPressed: () {
                        OTPViewmodel.goToEnterNewPass(context, role);
                      },
                      child: const Text(
                        'Verify code',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: 0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Resend Link
                  Center(
                    child: TextButton(
                      onPressed: () {
                        // Resend logic
                      },
                      child: RichText(
                        text: TextSpan(
                          text: 'Didn\'t receive the code? ',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                          children: [
                            TextSpan(
                              text: 'Resend',
                              style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 48),
                  // Branding Icons
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sports_basketball_rounded, color: AppColors.fg(0.10), size: 28),
                        SizedBox(width: 32),
                        Icon(Icons.insights_rounded, color: AppColors.fg(0.10), size: 28),
                        SizedBox(width: 32),
                        Icon(Icons.emoji_events_rounded, color: AppColors.fg(0.10), size: 28),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpSquare() {
    return Container(
      width: 48,
      height: 56,
      decoration: BoxDecoration(
        color: fieldBgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fieldBorderColor),
      ),
      alignment: Alignment.center,
      child: TextField(
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w600),
        decoration: InputDecoration(border: InputBorder.none),
      ),
    );
  }
}
