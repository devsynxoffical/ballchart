import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/legal/app_legal_urls.dart';
import 'package:ballchart/core/repositories/auth_repository.dart';
import 'package:ballchart/core/widgets/app_ui.dart';

/// Coaches and players get a new password from their academy. Academy admins
/// get a code by email.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _repo = AuthRepository();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _done = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    String? problem;
    if (!email.contains('@')) {
      problem = 'Enter the email of your academy account';
    } else if (_codeSent && _code.text.trim().length != 8) {
      problem = 'Enter the 8 digits from the email';
    } else if (_codeSent && _password.text.trim().length < 6) {
      problem = 'Use at least 6 characters for the new password';
    }
    setState(() {
      _error = problem;
      _busy = problem == null;
    });
    if (problem != null) return;

    try {
      if (_codeSent) {
        await _repo.resetAdminPassword(email: email, code: _code.text.trim(), newPassword: _password.text.trim());
      } else {
        await _repo.requestAdminResetCode(email);
      }
      if (!mounted) return;
      setState(() {
        _done = _codeSent;
        _codeSent = true;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _busy = false;
        _error = message.startsWith('SERVER_ERROR') || message.startsWith('Not Found')
            ? 'Reset by email is not available yet. Please contact support.'
            : message;
      });
    }
  }

  TextStyle get _title => TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700);
  TextStyle get _body => TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.45);

  Widget _adminCard() {
    if (_done) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Password changed', style: _title),
            const SizedBox(height: 4),
            Text('Sign in with your new password.', style: _body),
          ],
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Academy admins', style: _title),
          const SizedBox(height: 4),
          Text(
            _codeSent
                ? 'If this email belongs to an academy admin, a code is on its way. It works for 15 minutes.'
                : 'We send a code to the email of your academy account.',
            style: _body,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            enabled: !_codeSent,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: const InputDecoration(labelText: 'Code'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: AppColors.danger, fontSize: 14, height: 1.4)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'One moment' : (_codeSent ? 'Set new password' : 'Send code')),
          ),
          if (_codeSent)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _codeSent = false;
                        _error = null;
                        _code.clear();
                      }),
              child: const Text('Use another email or send a new code'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(
              'Forgot your password?',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 28),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Coaches and players', style: _title),
                  const SizedBox(height: 4),
                  Text(
                    'Ask your academy admin for a new password. You choose your own when you sign in with it.',
                    style: _body,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _adminCard(),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to sign in'),
            ),
            TextButton(
              onPressed: () => AppLegalUrls.contactSupport(context),
              child: const Text('Contact support'),
            ),
          ],
        ),
      ),
    );
  }
}
