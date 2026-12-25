import 'dart:convert';
import 'package:ballchart/core/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';

class EditAcademyDialog extends StatefulWidget {
  final String currentName;
  final String? currentLogo;
  final String currentOwner;
  final String currentEmail;

  const EditAcademyDialog({
    super.key,
    required this.currentName,
    this.currentLogo,
    required this.currentOwner,
    required this.currentEmail,
  });

  @override
  State<EditAcademyDialog> createState() => _EditAcademyDialogState();
}

class _AcademyTheme {
  static Color get primaryContainer => AppColors.primary;
  static Color get surfaceDim => AppColors.bg;
  static Color get surfaceContainer => AppColors.surface;
  static Color get outline => AppColors.textMuted;
}

class _EditAcademyDialogState extends State<EditAcademyDialog> {
  late TextEditingController _nameController;
  late TextEditingController _ownerController;
  late TextEditingController _emailController;
  bool _isLoading = false;
  String? _logoDataUri;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _ownerController = TextEditingController(text: widget.currentOwner);
    _emailController = TextEditingController(text: widget.currentEmail);
    _logoDataUri = widget.currentLogo;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ownerController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _updateAcademy() async {
    final name = _nameController.text.trim();
    final owner = _ownerController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    
    if (name.isEmpty || owner.isEmpty || email.isEmpty) {
      AppMessenger.show(
        context,
        message: 'Please fill academy name, director name, and email',
        kind: AppMessageKind.warning,
      );
      return;
    }
    if (!email.contains('@')) {
      AppMessenger.show(
        context,
        message: 'Please enter a valid email address',
        kind: AppMessageKind.warning,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final provider = context.read<AcademyProvider>();
      await provider.updateAcademyProfileInBackend(
        academyName: name,
        ownerName: owner,
        ownerEmail: email,
        logoUrl: _logoDataUri,
        showSuccessMessage: false,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        AppMessenger.show(
          context,
          message: e.toString().replaceAll('Exception: ', ''),
          kind: AppMessageKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _AcademyTheme.surfaceDim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Academy profile',
                style: TextStyle(
                  color: _AcademyTheme.primaryContainer,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Update Information',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 32),
            _buildLogoPicker(),
            const SizedBox(height: 32),
            _buildField('Official name', _nameController),
              const SizedBox(height: 24),
              _buildField('Director name', _ownerController),
              const SizedBox(height: 24),
              _buildField('Contact email', _emailController),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _updateAcademy,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AcademyTheme.primaryContainer,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(color: AppColors.onPrimary)
                      : const Text(
                          'Save changes',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Center(
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: _AcademyTheme.outline, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoPicker() {
    return Center(
      child: GestureDetector(
        onTap: _pickLogo,
        child: Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: _AcademyTheme.surfaceContainer,
                shape: BoxShape.circle,
                border: Border.all(color: _AcademyTheme.primaryContainer.withOpacity(0.5), width: 2),
              ),
              child: ClipOval(
                child: _logoDataUri != null
                    ? (_logoDataUri!.startsWith('data:')
                        ? Image.memory(base64Decode(_logoDataUri!.split(',')[1]), fit: BoxFit.cover)
                        : Image.network(_logoDataUri!, fit: BoxFit.cover))
                    : Image.asset('basketball_icon.png', fit: BoxFit.cover),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: _AcademyTheme.primaryContainer, shape: BoxShape.circle),
                child: Icon(Icons.camera_alt_rounded, color: AppColors.onPrimary, size: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickLogo() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _logoDataUri = 'data:image/png;base64,${base64Encode(bytes)}';
    });
  }

  Widget _buildField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _AcademyTheme.outline,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
        TextField(
          controller: controller,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 18),
          decoration: InputDecoration(
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.fg(0.22)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _AcademyTheme.primaryContainer),
            ),
          ),
        ),
      ],
    );
  }
}
