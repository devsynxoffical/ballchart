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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: surfaceContainer,
        border: Border(bottom: BorderSide(color: AppColors.fg(0.08))),
      ),
      child: Row(
        children: [
          Icon(Icons.admin_panel_settings_rounded, color: primaryContainer, size: 24),
          const SizedBox(width: 16),
          Text('Initialize personnel', style: TextStyle(color: primaryGold, fontWeight: FontWeight.w600, fontSize: 13, letterSpacing: 0)),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close, color: AppColors.textHint, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildInitializePhase() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressIndicator(),
          const SizedBox(height: 32),
          _buildSectionHeader('Details'),
          const SizedBox(height: 16),
          _buildProfilePhotoSection(),
          const SizedBox(height: 16),
          _buildTextField('Full name', 'e.g. Marcus Sterling', _nameController),
          const SizedBox(height: 12),
          _buildTextField('Login email', 'name@academy.pro', _emailController),
          const SizedBox(height: 12),
          _buildTextField('Password', '••••••••', _passwordController, isPassword: true),
          const SizedBox(height: 32),
          _buildSectionHeader('Role'),
          const SizedBox(height: 16),
          ..._roles.map((role) => _buildRoleCard(role)),
          if (_selectedRole == 'Other role') ...[
            const SizedBox(height: 16),
            _buildTextField('Role title', 'e.g. Skills coach', _customRoleController),
          ],
          const SizedBox(height: 32),
          _buildTacticalPermissions(),
          const SizedBox(height: 32),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_errorMessage!, style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w600)),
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
          Text('Onboarding success', style: TextStyle(color: primaryContainer, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
          const SizedBox(height: 8),
          Text('Personnel Record Created', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 32),
          _buildCredentialCard(),
          const SizedBox(height: 32),
          Text('Share these credentials with the staff member. They can sign in immediately to the performance portal.', textAlign: TextAlign.center, style: TextStyle(color: outline, fontSize: 12)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryContainer,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Return to portal', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0)),
            ),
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
          _buildHandoverRow('Password', _passwordController.text),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: 'Email: ${_emailController.text}\nPassword: ${_passwordController.text}'));
              AppMessenger.showSnackBar(context, const SnackBar(content: Text('Credentials copied')));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: surfaceHighest, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.content_copy_rounded, color: primaryGold, size: 16),
                  SizedBox(width: 8),
                  Text('Smart copy credentials', style: TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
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
        Text(label, style: TextStyle(color: outline, fontSize: 11, fontWeight: FontWeight.w600)),
        Text(value, style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Progress phase', style: TextStyle(color: outline, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
            Text('1 / 2', style: TextStyle(color: primaryContainer, fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 4,
          width: double.infinity,
          decoration: BoxDecoration(color: surfaceHighest, borderRadius: BorderRadius.circular(2)),
          child: Row(
            children: [
              Expanded(child: Container(decoration: BoxDecoration(color: primaryContainer, borderRadius: BorderRadius.circular(2)))),
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: AppColors.textPrimary.withOpacity(0.05))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(title, style: TextStyle(color: primaryGold, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ),
        Expanded(child: Container(height: 1, color: AppColors.textPrimary.withOpacity(0.05))),
      ],
    );
  }

  Widget _buildTextField(String label, String hint, TextEditingController controller, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: outline, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword && !_isPasswordVisible,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.fg(0.08)),
            filled: true,
            fillColor: surfaceContainer,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            suffixIcon: isPassword ? IconButton(
              icon: Icon(_isPasswordVisible ? Icons.visibility_off : Icons.visibility, color: AppColors.textHint, size: 18),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ) : null,
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard(String role) {
    final bool isSelected = _selectedRole == role;
    final Color roleColor = role == 'Coach' ? AppColors.info : (role == 'Assistant Coach' ? const Color(0xFFA855F7) : primaryGold);
    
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
                child: Icon(role == 'Coach' ? Icons.psychology : (role == 'Assistant Coach' ? Icons.groups : Icons.settings_input_component), color: roleColor, size: 20),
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
                      style: TextStyle(color: outline, fontSize: 11),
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
            Text('Access rights', style: TextStyle(color: primaryGold, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(color: surfaceContainer, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.textPrimary.withOpacity(0.05))),
          child: Column(
            children: [
              _buildPermissionToggle('Create Player', 'Add new players to roster', 'createPlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Modify Profile', 'Edit stats and bio data', 'updatePlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Delete Profile', 'Permanent removal of entities', 'deletePlayer'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage Teams', 'Shift personnel between teams', 'createTeam'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage Staff', 'Control academy personnel', 'manageStaff'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Create Game', 'Schedule games and scrimmages', 'createBattle'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage Game', 'Edit and oversee scheduled games', 'manageBattle'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Create Strategy', 'Author strategic plays', 'createStrategy'),
              Divider(color: AppColors.fg(0.08), height: 1),
              _buildPermissionToggle('Manage Strategy', 'Implement academy strategy', 'manageStrategy'),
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
              Text(sub, style: TextStyle(color: outline, fontSize: 11)),
            ],
          ),
          Switch(
            value: _permissions[key] ?? false,
            onChanged: (v) {
              setState(() => _permissions[key] = v);
            },
            activeColor: primaryContainer,
            activeTrackColor: primaryContainer.withOpacity(0.3),
            inactiveThumbColor: outline,
            inactiveTrackColor: surfaceHighest,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _createStaff,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryContainer,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isLoading 
          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
          : const Text('Create account', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0, fontSize: 13)),
      ),
    );
  }

  Widget _buildProfilePhotoSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outline.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: primaryContainer.withOpacity(0.3), width: 2),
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
          const SizedBox(height: 12),
          Text(
            'Profile Photo',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to upload photo',
            style: TextStyle(
              color: outline.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
