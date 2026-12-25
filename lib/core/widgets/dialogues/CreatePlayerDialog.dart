import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:flutter/services.dart';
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
  static Color get primary => AppColors.primary;
  static Color get primaryContainer => AppColors.primary;
  static Color get surfaceDim => AppColors.bg;
  static Color get surfaceContainer => AppColors.surface;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get surfaceHighest => AppColors.surfaceRaised;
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
      Navigator.pop(context);

      widget.onPlayerCreated?.call({
        'name': name,
        'email': email,
        'tempPassword': password,
        'number': _numberController.text.trim(),
        'position': _selectedPosition,
        'profileImageUrl': profileImageUrl ?? '',
      });

      _showCredentialsDialog(context, name, email, password);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().toUpperCase().replaceAll('EXCEPTION: ', '');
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: _AcademyTheme.primaryContainer),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text('Add player', style: TextStyle(color: _AcademyTheme.primaryContainer, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 32),
            _buildPhotoSection(),
            const SizedBox(height: 48),
            _buildInput('Full name', 'e.g. Marcus Thompson', _nameController),
            const SizedBox(height: 32),
            _buildInput('Login email', 'e.g. thompson.m@eliteacademy.pro', _emailController, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 32),
            _buildPasswordInput(),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(child: _buildJerseyInput()),
                const SizedBox(width: 24),
                Expanded(child: _buildPositionDropdown()),
              ],
            ),
            const SizedBox(height: 40),
            _buildDirectiveCard(),
            if (_errorMessage != null) ...[
              const SizedBox(height: 24),
              Text(_errorMessage!, style: TextStyle(color: _AcademyTheme.error, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
            ],
            const SizedBox(height: 120),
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
                width: 120,
                height: 120,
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
          Text('Upload player profile image', style: TextStyle(color: _AcademyTheme.outline, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ],
      ),
    );
  }

  Widget _buildJerseyInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jersey number', style: TextStyle(color: _AcademyTheme.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        TextField(
          controller: _numberController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: '07',
            hintStyle: TextStyle(color: AppColors.textPrimary.withOpacity(0.1)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.surfaceHighest, width: 2)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.primaryContainer, width: 2)),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildInput(String label, String hint, TextEditingController controller, {TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: _AcademyTheme.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.textPrimary.withOpacity(0.1)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.surfaceHighest, width: 2)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.primaryContainer, width: 2)),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Secured password', style: TextStyle(color: _AcademyTheme.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        TextField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: '••••••••••••',
            hintStyle: TextStyle(color: AppColors.textPrimary.withOpacity(0.1)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.surfaceHighest, width: 2)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.primaryContainer, width: 2)),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            suffixIcon: IconButton(
              icon: Icon(_isPasswordVisible ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: _AcademyTheme.outline, size: 20),
              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPositionDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Position', style: TextStyle(color: _AcademyTheme.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        DropdownButtonFormField<String>(
          value: _selectedPosition,
          dropdownColor: _AcademyTheme.surfaceContainer,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.surfaceHighest, width: 2)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _AcademyTheme.primaryContainer, width: 2)),
            contentPadding: EdgeInsets.symmetric(vertical: 10),
          ),
          items: _positions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) => setState(() => _selectedPosition = v!),
        ),
      ],
    );
  }

  Widget _buildDirectiveCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _AcademyTheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _AcademyTheme.tertiaryContainer, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Academy directive', style: TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
                SizedBox(height: 6),
                Text(
                  'Initializing a new player creates a unique tactical profile and grants immediate access to the performance dashboard and court analytics.',
                  style: TextStyle(color: _AcademyTheme.outline, fontSize: 11, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, _AcademyTheme.surfaceDim.withOpacity(0.8), _AcademyTheme.surfaceDim],
        ),
      ),
      child: GestureDetector(
        onTap: _createPlayer,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.primary, AppColors.primary]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: _AcademyTheme.primaryContainer.withOpacity(0.2), blurRadius: 20)],
          ),
          child: _isLoading 
            ? Center(child: CircularProgressIndicator(color: AppColors.onPrimary))
            : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Initialize player', style: TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 0)),
                SizedBox(width: 12),
                Icon(Icons.bolt_rounded, color: AppColors.onPrimary, size: 20),
              ],
            ),
        ),
      ),
    );
  }

  void _showCredentialsDialog(BuildContext context, String name, String email, String password) {
    showDialog(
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
              Text('Player initialized', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              _credentialBox('Email', email),
              const SizedBox(height: 12),
              _credentialBox('Temporary password', password),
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
                      child: Text('Copy', style: TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(backgroundColor: _AcademyTheme.primaryContainer, foregroundColor: AppColors.onPrimary),
                      child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11)),
                    ),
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
          Text(label, style: TextStyle(color: _AcademyTheme.outline, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: _AcademyTheme.primaryContainer, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ],
      ),
    );
  }
}
