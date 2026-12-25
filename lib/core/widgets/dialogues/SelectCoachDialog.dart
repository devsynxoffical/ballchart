import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/widgets/custom_button.dart';
import 'package:ballchart/core/widgets/dialogues/CreateStaffDialog.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:ballchart/features/staff/service/staff_service.dart';

class SelectCoachDialog extends StatefulWidget {
  final String role; // 'Coach' or 'Assistant Coach'
  final Function(Map<String, dynamic> coach) onCoachSelected;

  const SelectCoachDialog({
    super.key,
    required this.role,
    required this.onCoachSelected,
  });

  @override
  State<SelectCoachDialog> createState() => _SelectCoachDialogState();
}

class _SelectCoachDialogState extends State<SelectCoachDialog> {
  final StaffService _staffService = StaffService();
  List<Map<String, dynamic>> _availableStaff = [];
  bool _isLoading = true;

  String? _selectedCoachEmail;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    try {
      final staff = await _staffService.getStaffCredentials();
      _availableStaff = staff.map((s) {
        final role = (s['role'] ?? '').toString();
        final map = s is Map ? Map<String, dynamic>.from(s as Map) : <String, dynamic>{};
        return {
          'name': s['username'] ?? 'Staff',
          'email': s['email'] ?? '',
          'role': role == 'assistant_coach' ? 'Assistant' : 'Coach',
          'avatarUrl': pickAvatarUrl(raw: map),
        };
      }).toList();
    } catch (_) {
      _availableStaff = [];
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addNewStaff(Map<String, dynamic> newStaff) {
    setState(() {
      _availableStaff.insert(0, newStaff); // Add to top
      _selectedCoachEmail = newStaff['email']; // Auto-select
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.fg(0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Header
            Row(
              children: [
                 CircleAvatar(
                  backgroundColor: AppColors.green,
                  child: Icon(Icons.person_search, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Select ${widget.role}',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Available Staff',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                ),
                TextButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => CreateStaffDialog(
                        initialRole: widget.role,
                        onStaffCreated: _addNewStaff,
                      ),
                    );
                  },
                  icon: Icon(Icons.add, size: 16, color: AppColors.green),
                  label: Text('Add New', style: TextStyle(color: AppColors.green)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            /// Staff List
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                shrinkWrap: true,
                itemCount: _availableStaff.length,
                itemBuilder: (context, index) {
                  final staff = _availableStaff[index];
                  final isSelected = _selectedCoachEmail == staff['email'];

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCoachEmail = staff['email'];
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.green.withOpacity(0.2) : AppColors.textPrimary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.green : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: staff['name']?.toString() ?? 'Staff',
                            imageUrl: staff['avatarUrl']?.toString(),
                            size: 40,
                            usePersonIconFallback: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  staff['name']!,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  staff['role']!,
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_circle, color: AppColors.green),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            /// Action Buttons
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Cancel',
                    backgroundColor: Colors.transparent,
                    textColor: AppColors.textMuted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomButton(
                    text: 'Assign',
                    backgroundColor: AppColors.green,
                    textColor: AppColors.textPrimary,
                    onPressed: _selectedCoachEmail == null
                        ? null
                        : () {
                            final selectedStaff = _availableStaff.firstWhere(
                              (s) => s['email'] == _selectedCoachEmail,
                            );
                            widget.onCoachSelected(selectedStaff);
                            Navigator.pop(context);
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
