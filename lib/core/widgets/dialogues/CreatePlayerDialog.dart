import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:ballchart/features/staff/service/staff_service.dart';

class CreatePlayerDialog extends StatefulWidget {
  final Function(Map<String, String> player)? onPlayerCreated;
  final String? teamId;

  const CreatePlayerDialog({super.key, this.onPlayerCreated, this.teamId});

  @override
  State<CreatePlayerDialog> createState() => _CreatePlayerDialogState();
}

class _AcademyTheme {
  static Color get primaryContainer => AppColors.primary;
  static Color get surfaceDim => AppColors.bg;
  static Color get surfaceContainer => AppColors.surface;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outline => AppColors.textMuted;
  static Color get tertiaryContainer => AppColors.info;
  static Color get error => AppColors.danger;
}

class _CreatePlayerDialogState extends State<CreatePlayerDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _numberController = TextEditingController();

  final StaffService _staffService = StaffService();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  String? _errorMessage;
  String? _profileImagePath;

  String _selectedPosition = 'PG';
  final List<String> _positions = ['PG', 'SG', 'SF', 'PF', 'C'];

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

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _createPlayer() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'All fields are required');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String? profileImageUrl;
      
      // Upload image if selected
      if (_profileImagePath != null) {
        profileImageUrl = await _staffService.uploadImage(File(_profileImagePath!));
      }

      await _staffService.createPlayer(
        name: name,
        email: email,
        password: password,
        teamId: widget.teamId,
        number: _numberController.text.trim(),
        position: _selectedPosition,
        profileImageUrl: profileImageUrl, // This is now nullable in the service
      );

      if (!mounted) return;
      await _showCredentialsDialog(context, name, email, password);
      if (!mounted) return;
      Navigator.pop(context);

      widget.onPlayerCreated?.call({
        'name': name,
        'email': email,
        'number': _numberController.text.trim(),
        'position': _selectedPosition,
        'profileImageUrl': profileImageUrl ?? '',
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AcademyTheme.surfaceDim,
      appBar: AppBar(
        backgroundColor: _AcademyTheme.surfaceDim,
        elevation: 0,
        leading: const CloseButton(),
        title: Text('Add player'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 18),
            _buildPhotoSection(),
            const SizedBox(height: 28),
            _buildInput('Full name', 'Marcus Thompson', _nameController),
            const SizedBox(height: 18),
            _buildInput('Login email', 'name@email.com', _emailController, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 18),
            _buildPasswordInput(),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: _buildJerseyInput()),
                const SizedBox(width: 14),
                Expanded(child: _buildPositionDropdown()),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'The player signs in with this email and password. You see the password once after saving, then the player chooses their own.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.45),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 24),
              Text(_errorMessage!, style: TextStyle(color: _AcademyTheme.error, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomAction(),
    );
  }

  Widget _buildPhotoSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _AcademyTheme.outline.withOpacity(0.2), style: BorderStyle.none),
                  color: _AcademyTheme.surfaceHigh,
                ),
                child: _profileImagePath != null
                    ? ClipOval(
                        child: Image.file(
                          File(_profileImagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Center(child: Icon(Icons.person, color: _AcademyTheme.outline, size: 32));
                          },
                        ),
                      )
                    : Center(child: Icon(Icons.add_a_photo_rounded, color: _AcademyTheme.outline, size: 32)),
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _AcademyTheme.primaryContainer, shape: BoxShape.circle),
                  child: Icon(Icons.edit, color: AppColors.onPrimary, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Add photo', style: TextStyle(color: _AcademyTheme.outline, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ],
      ),
    );
  }

  Widget _buildJerseyInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jersey number', style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _numberController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: '07',),
        ),
      ],
    );
  }

  Widget _buildInput(String label, String hint, TextEditingController controller, {TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,),
        ),
      ],
    );
  }

  Widget _buildPasswordInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Password', style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: '••••••••••••',
            suffixIcon: IconButton(
              icon: Icon(_isPasswordVisible ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: _AcademyTheme.outline, size: 20),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),),
        ),
      ],
    );
  }

  Widget _buildPositionDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Position', style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          value: _selectedPosition,
          dropdownColor: _AcademyTheme.surfaceContainer,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(),
          items: _positions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) => setState(() => _selectedPosition = v!),
        ),
      ],
    );
  }

  Widget _buildBottomAction() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _createPlayer,
            child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Add player'),
          ),
        ),
      ),
    );
  }

  Future<void> _showCredentialsDialog(BuildContext context, String name, String email, String password) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _AcademyTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _AcademyTheme.primaryContainer.withOpacity(0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, color: _AcademyTheme.tertiaryContainer, size: 56),
              const SizedBox(height: 16),
              Text('Player added', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              _credentialBox('Email', email),
              const SizedBox(height: 12),
              _credentialBox('First password', password),
              const SizedBox(height: 12),
              Text(
                'This password is shown only now. The player picks a new one at the first sign-in.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: 'Email: $email\nPassword: $password'));
                        AppMessenger.showSnackBar(context, const SnackBar(content: Text('Copied to clipboard')));
                      },
                      style: OutlinedButton.styleFrom(side: BorderSide(color: _AcademyTheme.outline.withOpacity(0.3))),
                      child: Text('Copy', style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Done'),),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _credentialBox(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _AcademyTheme.surfaceDim, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: _AcademyTheme.outline, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: _AcademyTheme.primaryContainer, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ],
      ),
    );
  }
}
