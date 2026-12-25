import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'dart:io';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/features/staff/service/staff_service.dart';

class CreateStaffDialog extends StatefulWidget {
  final String initialRole;
  final FutureOr<void> Function(Map<String, dynamic> staff)? onStaffCreated;

  const CreateStaffDialog({
    super.key,
    required this.initialRole,
    this.onStaffCreated,
  });

  @override
  State<CreateStaffDialog> createState() => _CreateStaffDialogState();
}

class _CreateStaffDialogState extends State<CreateStaffDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _customRoleController = TextEditingController();

  final StaffService _staffService = StaffService();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isSuccess = false;
  String? _errorMessage;
  String? _profileImagePath;

  late String _selectedRole;
  final List<String> _roles = ['Coach', 'Assistant Coach', 'Other role'];
  
  final Map<String, bool> _permissions = {
    'createPlayer': true,
    'updatePlayer': true,
    'deletePlayer': false,
    'createTeam': true,
    'manageStaff': false,
    'createBattle': false,
    'manageBattle': false,
    'createStrategy': false,
    'manageStrategy': false,
  };

  static Color get primaryGold => AppColors.primary;
  static Color get primaryContainer => AppColors.primary;
  static Color get surfaceDim => AppColors.bg;
  static Color get surfaceContainer => AppColors.surface;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get surfaceHighest => AppColors.surfaceRaised;
  static Color get outline => AppColors.textMuted;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole.contains('Assistant')
        ? 'Assistant Coach'
        : (widget.initialRole.toLowerCase().contains('custom') || widget.initialRole.toLowerCase().contains('other')
            ? 'Other role'
            : 'Coach');
    _applyRoleDefaults(_selectedRole);
  }

  void _applyRoleDefaults(String role) {
    if (role == 'Coach') {
      _permissions['createPlayer'] = true;
      _permissions['updatePlayer'] = true;
      _permissions['deletePlayer'] = false;
      _permissions['createTeam'] = true;
      _permissions['manageStaff'] = false;
      _permissions['createBattle'] = true;
      _permissions['manageBattle'] = true;
      _permissions['createStrategy'] = true;
      _permissions['manageStrategy'] = true;
    } else if (role == 'Assistant Coach') {
      _permissions['createPlayer'] = true;
      _permissions['updatePlayer'] = false;
      _permissions['deletePlayer'] = false;
      _permissions['createTeam'] = false;
      _permissions['manageStaff'] = false;
      _permissions['createBattle'] = false;
      _permissions['manageBattle'] = false;
      _permissions['createStrategy'] = false;
      _permissions['manageStrategy'] = false;
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _profileImagePath = image.path;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to pick image: $e';
      });
    }
  }

  Future<void> _createStaff() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please fill in every field');
      return;
    }

    // Check if email already exists
    try {
      final existingStaff = await _staffService.getStaffCredentials();
      final emailExists = existingStaff.any((staff) => staff['email'] == email);
      if (emailExists) {
        setState(() => _errorMessage = 'This email is already registered');
        return;
      }
    } catch (e) {
      // Continue if check fails
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final roleKey = _selectedRole == 'Other role' ? 'custom' : _selectedRole.toLowerCase().replaceAll(' ', '_');
      final perms = Map<String, bool>.from(_permissions);
      perms['readPlayer'] = perms['readPlayer'] ?? true;
      await widget.onStaffCreated?.call({
        'name': name,
        'email': email,
        'password': password,
        'role': roleKey,
        if (roleKey == 'custom' && _customRoleController.text.trim().isNotEmpty)
          'customRoleName': _customRoleController.text.trim(),
        'permissions': perms,
      });

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        width: 450,
        decoration: BoxDecoration(
          color: surfaceDim,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.fg(0.08)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAppBar(),
              Flexible(child: _isSuccess ? _buildSuccessPhase() : _buildInitializePhase()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _isSuccess ? 'Staff added' : 'Add staff',
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ),
          const CloseButton(),
        ],
      ),
    );
  }

  Widget _buildInitializePhase() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfilePhotoSection(),
          const SizedBox(height: 16),
          _buildTextField('Full name', 'Marcus Sterling', _nameController),
          const SizedBox(height: 12),
          _buildTextField('Login email', 'name@email.com', _emailController),
          const SizedBox(height: 12),
          _buildTextField('Password', '••••••••', _passwordController, isPassword: true),
          const SizedBox(height: 20),
          _buildSectionHeader('Role'),
          const SizedBox(height: 16),
          ..._roles.map((role) => _buildRoleCard(role)),
          if (_selectedRole == 'Other role') ...[
            const SizedBox(height: 16),
            _buildTextField('Role title', 'Skills coach', _customRoleController),
          ],
          const SizedBox(height: 20),
          _buildTacticalPermissions(),
          const SizedBox(height: 20),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_errorMessage!, style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildSuccessPhase() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: primaryContainer.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(Icons.check_circle_rounded, color: primaryContainer, size: 48),
          ),
          const SizedBox(height: 24),
          Text('Account created', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          _buildCredentialCard(),
          const SizedBox(height: 20),
          Text('Share these details now, the password is not shown again. They choose their own at the first sign-in.', textAlign: TextAlign.center, style: TextStyle(color: outline, fontSize: 12)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),),
          ),
        ],
      ),
    );
  }

  Widget _buildCredentialCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryContainer.withOpacity(0.2)),
        gradient: LinearGradient(colors: [surfaceContainer, surfaceHigh.withOpacity(0.5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(
        children: [
          _buildHandoverRow('Login email', _emailController.text),
          Divider(color: AppColors.fg(0.08), height: 32),
          _buildHandoverRow('First password', _passwordController.text),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: 'Email: ${_emailController.text}\nPassword: ${_passwordController.text}'));
              AppMessenger.showSnackBar(context, const SnackBar(content: Text('Copied')));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: surfaceHighest, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.content_copy_rounded, color: primaryGold, size: 16),
                  SizedBox(width: 8),
                  Text('Copy sign-in details', style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandoverRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: outline, fontSize: 12, fontWeight: FontWeight.w600)),
        Text(value, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildSectionHeader(String title) => SectionHeader(title);

  Widget _buildTextField(String label, String hint, TextEditingController controller, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword && !_isPasswordVisible,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: isPassword ? IconButton(
              icon: Icon(_isPasswordVisible ? Icons.visibility_off : Icons.visibility, color: AppColors.textHint, size: 18),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ) : null,),
        ),
      ],
    );
  }

  Widget _buildRoleCard(String role) {
    final bool isSelected = _selectedRole == role;
    final Color roleColor = AppColors.primary;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedRole = role;
          _applyRoleDefaults(role);
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? roleColor.withOpacity(0.05) : surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? roleColor.withOpacity(0.3) : AppColors.textPrimary.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: roleColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(role == 'Coach' ? Icons.sports_rounded : (role == 'Assistant Coach' ? Icons.groups : Icons.tune_rounded), color: roleColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(role, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                    Text(
                      role == 'Coach'
                          ? 'Head coaching role'
                          : (role == 'Assistant Coach' ? 'Assistant coaching role' : 'Set a role title and access rights'),
                      style: TextStyle(color: outline, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isSelected) 
                Icon(Icons.check_circle_rounded, color: roleColor, size: 20)
              else 
                Container(width: 20, height: 20, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.fg(0.08), width: 2))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTacticalPermissions() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Access rights', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: surfaceContainer, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.textPrimary.withOpacity(0.05))),
          child: Column(
            children: [
              _buildPermissionToggle('Add players', 'Create player accounts', 'createPlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Edit players', 'Change stats and details', 'updatePlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Delete players', 'Remove players for good', 'deletePlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Create teams', 'Add teams to the academy', 'createTeam'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage staff', 'Add and edit other staff', 'manageStaff'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Create games', 'Schedule new games', 'createBattle'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage games', 'Edit and run games', 'manageBattle'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Create plays', 'Add to the playbook', 'createStrategy'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage plays', 'Edit and delete plays', 'manageStrategy'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionToggle(String title, String sub, String key) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
              Text(sub, style: TextStyle(color: outline, fontSize: 12)),
            ],
          ),
          Switch(
            value: _permissions[key] ?? false,
            onChanged: (v) {
              setState(() => _permissions[key] = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _createStaff,
        child: _isLoading 
          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
          : const Text('Create account'),),
    );
  }

  Widget _buildProfilePhotoSection() {
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: _profileImagePath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(_profileImagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(Icons.person, color: outline, size: 32);
                        },
                      ),
                    )
                  : Icon(Icons.add_a_photo, color: outline, size: 32),
            ),
          ),
          const SizedBox(height: 8),
          Text('Add photo', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
        ],
      ),
    );
  }
}
