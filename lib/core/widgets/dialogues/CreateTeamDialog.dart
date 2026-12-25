import 'package:ballchart/core/widgets/app_ui.dart';
import 'dart:convert';
import 'package:ballchart/core/utils/text_format.dart';
import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:image_picker/image_picker.dart';

import 'package:provider/provider.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';

class CreateTeamDialog extends StatefulWidget {
  final FutureOr<void> Function(
    String name,
    String ageGroup,
    Color color,
    String? logoPath,
    String? coachId,
    String? assistantId,
  )? onTeamCreated;

  const CreateTeamDialog({super.key, this.onTeamCreated});

  @override
  State<CreateTeamDialog> createState() => _CreateTeamDialogState();
}

class _AcademyTheme {
  static Color get primaryContainer => AppColors.primary;
  static Color get background => AppColors.bg;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outline => AppColors.textMuted;
  static Color get outlineVariant => AppColors.borderStrong;
}

class _CreateTeamDialogState extends State<CreateTeamDialog> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedTier = 'U-14';
  Color _selectedColor = _colors.first;
  String? _logoDataUri;
  final ImagePicker _imagePicker = ImagePicker();
  String? _selectedCoachId;
  String? _selectedAssistantId;
  bool _isSubmitting = false;

  final List<Map<String, String>> _tiers = [
    {'label': 'U-12', 'sub': 'Foundation'},
    {'label': 'U-14', 'sub': 'Development'},
    {'label': 'U-16', 'sub': 'Competitive'},
    {'label': 'U-19', 'sub': 'Professional'},
    {'label': 'OPEN', 'sub': 'Senior Squad'},
  ];

  // Fixed values: the colour is stored with the team, so it must not follow the app theme.
  static const List<Color> _colors = [
    Color(0xFFF26100),
    Color(0xFF1E66D0),
    Color(0xFFD12B2B),
    Color(0xFF1F9D55),
    Color(0xFF9B59B6),
    Color(0xFF0E8A8A),
    Color(0xFF34495E),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _logoDataUri = 'data:image/png;base64,${base64Encode(bytes)}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _AcademyTheme.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              _buildIdentityBranding(),
              const SizedBox(height: 16),
              _buildSectionTitle('Age group'),
              _buildOperationalTierGrid(),
              const SizedBox(height: 16),
              _buildSectionTitle('Team color'),
              _buildColorSignature(),
              const SizedBox(height: 16),
              _buildSectionTitle('Coaches'),
              _buildStaffAssignment(),
              const SizedBox(height: 24),
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'New team',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        const CloseButton(),
      ],
    );
  }

  Widget _buildIdentityBranding() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          button: true,
          label: 'Add team logo',
          child: InkWell(
            onTap: _pickLogo,
            borderRadius: BorderRadius.circular(14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 76,
                height: 76,
                color: AppColors.surfaceAlt,
                child: _logoDataUri != null
                    ? Image.memory(base64Decode(_logoDataUri!.split(',').last), fit: BoxFit.cover)
                    : Icon(Icons.add_photo_alternate_rounded, color: AppColors.textMuted, size: 28),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Team name',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
                decoration: const InputDecoration(hintText: 'Golden Eagles'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(padding: const EdgeInsets.only(bottom: 4), child: SectionHeader(title));
  }

  Widget _buildOperationalTierGrid() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tier in _tiers)
          ChoiceChip(
            label: Text(tier['label'] == 'OPEN' ? 'Open' : tier['label']!),
            selected: _selectedTier == tier['label'],
            showCheckmark: false,
            onSelected: (_) => setState(() => _selectedTier = tier['label']!),
            backgroundColor: AppColors.surfaceAlt,
            selectedColor: AppColors.primary,
            side: BorderSide(color: _selectedTier == tier['label'] ? AppColors.primary : AppColors.border),
            shape: const StadiumBorder(),
            labelStyle: TextStyle(
              color: _selectedTier == tier['label'] ? AppColors.onPrimary : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
      ],
    );
  }

  Widget _buildColorSignature() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final color in _colors)
          InkWell(
            onTap: () => setState(() => _selectedColor = color),
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _selectedColor == color ? AppColors.textPrimary : Colors.transparent,
                  width: 3,
                ),
              ),
              child: _selectedColor == color ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
            ),
          ),
      ],
    );
  }

  Widget _buildStaffAssignment() {
    return Consumer<AcademyProvider>(
      builder: (context, provider, _) {
        final coach = _selectedCoachId != null ? provider.getStaffById(_selectedCoachId) : null;
        final assistant = _selectedAssistantId != null ? provider.getStaffById(_selectedAssistantId) : null;

        return Column(
          children: [
            _staffSlot(
              'Head coach',
              coach?.name,
              coach?.role ?? 'Coach',
              coach?.profilePic,
              () => _showStaffSelection(true),
            ),
            const SizedBox(height: 10),
            _staffSlot(
              'Assistant coach',
              assistant?.name,
              assistant?.role ?? 'Assistant coach',
              assistant?.profilePic,
              () => _showStaffSelection(false),
            ),
          ],
        );
      },
    );
  }

  void _showStaffSelection(bool isCoach) {
    final provider = context.read<AcademyProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: _AcademyTheme.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: _AcademyTheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Text(isCoach ? 'Select head coach' : 'Select assistant coach', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                itemCount: provider.academy.staff.length,
                itemBuilder: (context, index) {
                  final s = provider.academy.staff[index];
                  return ListTile(
                    onTap: () {
                      setState(() {
                        if (isCoach) _selectedCoachId = s.id;
                        else _selectedAssistantId = s.id;
                      });
                      Navigator.pop(context);
                    },
                    selected: isCoach ? _selectedCoachId == s.id : _selectedAssistantId == s.id,
                    selectedTileColor: _AcademyTheme.primaryContainer.withOpacity(0.1),
                    leading: UserAvatar(
                      name: s.name,
                      imageUrl: s.profilePic,
                      size: 40,
                      usePersonIconFallback: true,
                      accentColor: _AcademyTheme.primaryContainer,
                      backgroundColor: _AcademyTheme.surfaceHigh,
                    ),
                    title: Text(s.name, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                    subtitle: Text(s.role.displayCase, style: TextStyle(color: _AcademyTheme.outline, fontSize: 12)),
                    trailing: Icon(Icons.add_circle_outline_rounded, color: _AcademyTheme.primaryContainer),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _staffSlot(String label, String? name, String? role, String? img, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (name != null)
            UserAvatar(name: name, imageUrl: img, size: 40)
          else
            const IconTile(Icons.person_add_rounded, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Text(
                  name != null ? label : 'Not chosen yet',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(Icons.expand_more_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmitting
                ? null
                : () async {
                    if (_nameController.text.isEmpty || widget.onTeamCreated == null) return;
                    setState(() => _isSubmitting = true);
                    try {
                      await widget.onTeamCreated!(
                        _nameController.text,
                        _selectedTier,
                        _selectedColor,
                        _logoDataUri,
                        _selectedCoachId,
                        _selectedAssistantId,
                      );
                      if (mounted) Navigator.pop(context, true);
                    } catch (_) {
                      // Host/dialog caller handles error feedback.
                    } finally {
                      if (mounted) setState(() => _isSubmitting = false);
                    }
                  },
            child: _isSubmitting
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                  )
                : const Text('Create team'),),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: _AcademyTheme.outline, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
        ),
      ],
    );
  }
}

extension WidgetExt on Widget {
  Widget toExpandedIf(bool condition) => condition ? SizedBox(width: double.infinity, child: this) : this;
}
