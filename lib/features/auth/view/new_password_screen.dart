import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/repositories/profile_repository.dart';
import 'package:ballchart/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:ballchart/features/profile/viewmodel/profile_viewmodel.dart';

/// Shown after signing in with a password that somebody else set.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _visible = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final next = _next.text.trim();
    String? problem;
    if (_current.text.isEmpty) {
      problem = 'Enter the password you were given';
    } else if (next.length < 6) {
      problem = 'Use at least 6 characters';
    } else if (next != _repeat.text.trim()) {
      problem = 'The new passwords do not match';
    }
    setState(() {
      _error = problem;
      _saving = problem == null;
    });
    if (problem != null) return;

    try {
      await ProfileRepository().changePassword(oldPassword: _current.text, newPassword: next);
      if (!mounted) return;
      final profile = context.read<ProfileViewmodel>();
      final user = profile.user?.copyWith(mustChangePassword: false);
      if (user == null) return;
      profile.setUser(user);
      AuthViewmodel.openHome(context, user);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _field(String label, TextEditingController controller, {bool last = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: !_visible,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
        decoration: InputDecoration(labelText: label),
        onSubmitted: last ? (_) => _saving ? null : _save() : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
            children: [
              Text(
                'Choose your password',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your current password was set for you. Pick one that only you know.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.45),
              ),
              const SizedBox(height: 28),
              _field('Password you were given', _current),
              _field('New password', _next),
              _field('Repeat new password', _repeat, last: true),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _visible = !_visible),
                  icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                  label: Text(_visible ? 'Hide passwords' : 'Show passwords'),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: AppColors.danger, fontSize: 14, height: 1.4)),
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving' : 'Save and continue'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => context.read<AuthViewmodel>().logout(context),
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
