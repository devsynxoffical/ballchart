import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/features/staff/service/staff_service.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/features/profile/viewmodel/profile_viewmodel.dart';
import 'package:ballchart/core/widgets/dialogues/CreateStaffDialog.dart';
import 'package:ballchart/core/widgets/dialogues/CreatePlayerDialog.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';

class StaffTab extends StatefulWidget {
  const StaffTab({super.key});

  @override
  State<StaffTab> createState() => _StaffTabState();
}

class _StaffTabState extends State<StaffTab> {
  final StaffService _staffService = StaffService();
  List<Map<String, dynamic>> _staffList = [];
  bool _isLoading = true;
  String? _error;

  // BallChart Design Tokens
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get cardColor => AppColors.surface;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _staffService.getStaffCredentials();
      _staffList = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatRole(String role) {
    switch (role) {
      case 'head_coach': return 'Head Coach';
      case 'assistant_coach': return 'Asst. Coach';
      case 'coach': return 'Coach';
      default: return role;
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'head_coach': return primaryColor;
      case 'assistant_coach': return const Color(0xFF8B5CF6);
      case 'coach': return AppColors.info;
      default: return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<ProfileViewmodel>().user;
    final role = user?.role ?? 'coach';

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: primaryColor));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: AppColors.fg(0.22), size: 64),
              const SizedBox(height: 16),
              Text(
                _error!.contains('Exception:') 
                  ? _error!.replaceAll('Exception: ', '')
                  : _error!,
                style: TextStyle(color: AppColors.textMuted), 
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadStaff,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0)),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Text(
            'Staff directory',
            style: TextStyle(
              color: primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage your elite coaching and analytical team.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 32),

          // Actions
          if (role == 'head_coach') ...[
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.person_add_rounded,
                    label: 'Add staff',
                    color: const Color(0xFF8B5CF6),
                    onTap: () => _showCreateStaffDialog(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.sports_basketball_rounded,
                    label: 'Add player',
                    color: AppColors.info,
                    onTap: () => _showCreatePlayerDialog(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],

          // "You" Card
          _buildStaffCard(
            name: user?.username ?? 'You',
            role: _formatRole(role),
            email: user?.email ?? '',
            roleColor: _roleColor(role),
            isYou: true,
          ),
          const SizedBox(height: 32),

          // Staff List
          if (_staffList.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Academy staff',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${_staffList.length}',
                    style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._staffList.map((staff) {
              final staffRole = staff['role'] ?? 'staff';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildStaffCard(
                  name: staff['username'] ?? 'Unknown',
                  role: _formatRole(staffRole),
                  email: staff['email'] ?? '',
                  roleColor: _roleColor(staffRole),
                  isYou: false,
                ),
              );
            }),
          ],

          if (_staffList.isEmpty && role == 'head_coach')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.textPrimary.withOpacity(0.05)),
              ),
              child: Column(
                children: [
                  Icon(Icons.badge_outlined, color: AppColors.textPrimary.withOpacity(0.1), size: 64),
                  const SizedBox(height: 16),
                  Text('No staff members registered', style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Invite coaches to start tracking', style: TextStyle(color: AppColors.fg(0.22), fontSize: 13)),
                ],
              ),
            ),
          
          const SizedBox(height: 100), // Bottom nav space
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 0)),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffCard({
    required String name,
    required String role,
    required String email,
    required Color roleColor,
    required bool isYou,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isYou ? roleColor.withOpacity(0.2) : AppColors.textPrimary.withOpacity(0.05),
          width: isYou ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(15),
            ),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0].displayCase : '?',
              style: TextStyle(color: roleColor, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isYou) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('Owner', style: TextStyle(color: primaryColor, fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      role.displayCase,
                      style: TextStyle(color: roleColor, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0),
                    ),
                    if (email.isNotEmpty && !isYou) ...[
                      const SizedBox(width: 8),
                      Text('•', style: TextStyle(color: AppColors.fg(0.22))),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          email,
                          style: TextStyle(color: AppColors.textHint, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.fg(0.22)),
        ],
      ),
    );
  }

  void _showCreateStaffDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => CreateStaffDialog(
        initialRole: 'Coach',
        onStaffCreated: (staffData) async {
          final provider = context.read<AcademyProvider>();
          try {
            await provider.addStaffToBackend(
              Staff(
                id: provider.nextId('s'),
                name: staffData['name'] ?? '',
                email: staffData['email'] ?? '',
                password: staffData['password'] ?? '',
                role: (staffData['role'] ?? 'coach').toString().toLowerCase().replaceAll(' ', '_'),
                customRoleName: staffData['customRoleName']?.toString(),
                assignedTeamIds: const [],
                permissions: Permissions.fromDynamic(staffData['permissions']),
              ),
            );
          } catch (_) {
            // addStaffToBackend surfaces error via provider.error
          }
          if (context.mounted) await _loadStaff();
        },
      ),
    );
  }

  void _showCreatePlayerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => CreatePlayerDialog(
        onPlayerCreated: (player) {},
      ),
    );
  }
}
