import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';
import '../../management/viewmodel/academy_provider.dart';
import 'package:ballchart/core/widgets/dialogues/CreateStaffDialog.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outlineColor => AppColors.textMuted;

  Staff? _selectedStaff;
  bool _isDetailPasswordVisible = false;
  final Set<String> _updatingPermissionKeys = <String>{};
  /// After a permission save, keep this staff's local permission flags for a short window
  /// so any late overview refresh cannot snap the switches back off.
  String? _pinnedStaffId;
  Permissions? _pinnedPermissions;
  DateTime? _pinUntil;

  String _staffRoleLabel(Staff s) {
    final role = s.role.toLowerCase();
    if (role == 'custom' && s.customRoleName != null && s.customRoleName!.trim().isNotEmpty) {
      return s.customRoleName!.trim();
    }
    return s.role.replaceAll('_', ' ').toLowerCase().replaceFirstMapped(RegExp('^.'), (m) => m[0]!.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Consumer<AcademyProvider>(
          builder: (context, provider, _) {
            // Keep selected staff in sync, but never overwrite while a permission
            // toggle request is in flight (that caused switches to snap back).
            // Also honor a short post-save pin so socket/overview races cannot flip toggles off.
            final pinActive = _pinnedStaffId != null &&
                _pinUntil != null &&
                DateTime.now().isBefore(_pinUntil!) &&
                _selectedStaff?.id == _pinnedStaffId;
            if (_selectedStaff != null &&
                _updatingPermissionKeys.isEmpty &&
                !pinActive) {
              try {
                final live =
                    provider.academy.staff.firstWhere((s) => s.id == _selectedStaff!.id);
                _selectedStaff = live;
              } catch (_) {
                _selectedStaff = null;
              }
            } else if (_selectedStaff != null &&
                pinActive &&
                _pinnedPermissions != null) {
              _selectedStaff!.permissions = _pinnedPermissions!;
            }

            return RefreshIndicator(
              onRefresh: () => provider.loadAdminOverview(force: true),
              color: primaryColor,
              backgroundColor: surfaceHigh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 96),
                children: [
                  PageTitle('Staff', subtitle: '${provider.academy.staff.length} in your academy'),
                  const SizedBox(height: 18),
                  _buildHierarchyTree(provider),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'staff_fab',
        onPressed: () => _showAddStaffDialog(context),
        backgroundColor: primaryColor,
        child: Icon(Icons.add_rounded, color: AppColors.onPrimary),
      ),
    );
  }

  /// Staff list. Tapping a person opens their details and access rights in place.
  Widget _buildHierarchyTree(AcademyProvider provider) {
    final staff = List<Staff>.from(provider.academy.staff);
    if (staff.isEmpty) {
      return EmptyCard(
        icon: Icons.badge_rounded,
        title: 'No staff yet',
        message: 'Add your coaches and choose what each of them can do.',
        action: 'Add staff',
        onAction: () => _showAddStaffDialog(context),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in staff) ...[
          _buildStaffRow(s),
          if (_selectedStaff?.id == s.id) ...[
            const SizedBox(height: 10),
            _buildStaffDetailCard(provider),
            const SizedBox(height: 10),
            _buildPermissionsCard(provider),
          ],
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildStaffRow(Staff s) {
    final selected = _selectedStaff?.id == s.id;
    return AppCard(
      onTap: () => setState(() {
        _selectedStaff = selected ? null : s;
        _isDetailPasswordVisible = false;
      }),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          UserAvatar(name: s.name, imageUrl: s.profilePic, size: 46),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 1),
                Text(_staffRoleLabel(s), style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
          Icon(
            selected ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildStaffDetailCard(AcademyProvider provider) {
    if (_selectedStaff == null) return const SizedBox();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _detailField('Login email', _selectedStaff!.email, (val) async {
            if (val.isEmpty) return;
            _selectedStaff!.email = val;
            await provider.updateStaffInBackend(_selectedStaff!);
          }),
          const SizedBox(height: 12),
          _detailField('Password', _selectedStaff!.password, (val) async {
             if (val.isEmpty) return;
             _selectedStaff!.password = val;
             await provider.updateStaffInBackend(_selectedStaff!);
             if (mounted) AppMessenger.showSnackBar(context, const SnackBar(content: Text('Password updated')));
          }, isPassword: true),
          const SizedBox(height: 12),
          _detailField('Full name', _selectedStaff!.name, (val) async {
            if (val.isEmpty) return;
            _selectedStaff!.name = val;
            await provider.updateStaffInBackend(_selectedStaff!);
          }),
          const SizedBox(height: 12),
          _detailField('Profile picture link', _selectedStaff!.profilePic ?? '', (val) async {
            _selectedStaff!.profilePic = val.isEmpty ? null : val;
            await provider.updateStaffInBackend(_selectedStaff!);
          }),
        ],
      ),
    );
  }

  Widget _detailField(String label, String value, Function(String) onSubmitted, {bool isPassword = false}) {
    final controller = TextEditingController(text: value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          obscureText: isPassword && !_isDetailPasswordVisible,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: isPassword ? '••••••••' : 'Not set',
            hintStyle: TextStyle(color: outlineColor.withOpacity(0.5)),
            filled: true,
            fillColor: bgColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isPassword)
                  IconButton(
                    onPressed: () => setState(() => _isDetailPasswordVisible = !_isDetailPasswordVisible),
                    icon: Icon(
                      _isDetailPasswordVisible ? Icons.visibility_off : Icons.visibility,
                      color: outlineColor,
                      size: 20,
                    ),
                  ),
                IconButton(onPressed: () => onSubmitted(controller.text), icon: Icon(Icons.check, color: primaryColor, size: 20)),
              ],
            ),
          ),
          onSubmitted: onSubmitted,
        ),
      ],
    );
  }

  Widget _buildPermissionsCard(AcademyProvider provider) {
    if (_selectedStaff == null) return const SizedBox();
    final p = _selectedStaff!.permissions;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: outlineColor.withOpacity(0.1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('Access rights'),
          const SizedBox(height: 8),
          _permissionSwitch('createPlayer', 'Add players', 'Create player accounts', p.createPlayer, (v) => _updatePermission(provider, 'createPlayer', v)),
          _permissionSwitch('updatePlayer', 'Edit players', 'Change stats and details', p.updatePlayer, (v) => _updatePermission(provider, 'updatePlayer', v)),
          _permissionSwitch('deletePlayer', 'Delete players', 'Remove players for good', p.deletePlayer, (v) => _updatePermission(provider, 'deletePlayer', v)),
          _permissionSwitch('createTeam', 'Create teams', 'Add teams to the academy', p.createTeam, (v) => _updatePermission(provider, 'createTeam', v)),
          _permissionSwitch('manageStaff', 'Manage staff', 'Add and edit other staff', p.manageStaff, (v) => _updatePermission(provider, 'manageStaff', v)),
          _permissionSwitch('createBattle', 'Create games', 'Schedule new games', p.createBattle, (v) => _updatePermission(provider, 'createBattle', v)),
          _permissionSwitch('manageBattle', 'Manage games', 'Edit and run games', p.manageBattle, (v) => _updatePermission(provider, 'manageBattle', v)),
          _permissionSwitch('createStrategy', 'Create plays', 'Add to the playbook', p.createStrategy, (v) => _updatePermission(provider, 'createStrategy', v)),
          _permissionSwitch('manageStrategy', 'Manage plays', 'Edit and delete plays', p.manageStrategy, (v) => _updatePermission(provider, 'manageStrategy', v)),
        ],
      ),
    );
  }

  Widget _permissionSwitch(
    String key,
    String title,
    String sub,
    bool value,
    Future<void> Function(bool) onChanged,
  ) {
    final isUpdating = _updatingPermissionKeys.contains(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 15)),
                Text(sub, style: TextStyle(color: outlineColor, fontSize: 13)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: isUpdating ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Future<void> _updatePermission(AcademyProvider provider, String key, bool value) async {
    if (_selectedStaff == null) return;
    final previous = _selectedStaff!.permissions.toMap();

    void apply(bool nextValue) {
      switch (key) {
        case 'createPlayer':
          _selectedStaff!.permissions.createPlayer = nextValue;
          break;
        case 'updatePlayer':
          _selectedStaff!.permissions.updatePlayer = nextValue;
          break;
        case 'deletePlayer':
          _selectedStaff!.permissions.deletePlayer = nextValue;
          break;
        case 'createTeam':
          _selectedStaff!.permissions.createTeam = nextValue;
          break;
        case 'manageStaff':
          _selectedStaff!.permissions.manageStaff = nextValue;
          break;
        case 'createBattle':
          _selectedStaff!.permissions.createBattle = nextValue;
          if (!nextValue) {
            _selectedStaff!.permissions.manageBattle = false;
          }
          break;
        case 'manageBattle':
          _selectedStaff!.permissions.manageBattle = nextValue;
          if (nextValue) {
            _selectedStaff!.permissions.createBattle = true;
          }
          break;
        case 'createStrategy':
          _selectedStaff!.permissions.createStrategy = nextValue;
          if (!nextValue) {
            _selectedStaff!.permissions.manageStrategy = false;
          }
          break;
        case 'manageStrategy':
          _selectedStaff!.permissions.manageStrategy = nextValue;
          if (nextValue) {
            _selectedStaff!.permissions.createStrategy = true;
          }
          break;
      }
    }

    setState(() {
      _updatingPermissionKeys.add(key);
      apply(value);
    });

    try {
      await provider.updateStaffInBackend(
        _selectedStaff!,
        refreshAfterUpdate: false,
        rethrowOnError: true,
        announceSuccess: false,
      );
      if (!mounted) return;
      _pinnedStaffId = _selectedStaff!.id;
      _pinnedPermissions = Permissions.fromMap(_selectedStaff!.permissions.toMap());
      _pinUntil = DateTime.now().add(const Duration(seconds: 8));
      // Prefer the local saved permissions over any stale overview row.
      try {
        final live =
            provider.academy.staff.firstWhere((s) => s.id == _selectedStaff!.id);
        live.permissions = _pinnedPermissions!;
        _selectedStaff = live;
      } catch (_) {}
      if (mounted) setState(() {});
      AppMessenger.show(
        context,
        message: 'Permission updated',
        kind: AppMessageKind.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _selectedStaff!.permissions = Permissions.fromMap(previous);
      });
      AppMessenger.show(
        context,
        message: 'Failed to update permission: ${e.toString().replaceAll('Exception: ', '')}',
        kind: AppMessageKind.error,
      );
    } finally {
      if (mounted) {
        setState(() => _updatingPermissionKeys.remove(key));
      }
    }
  }

  Future<void> _showAddStaffDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => CreateStaffDialog(
        initialRole: 'Coach',
        onStaffCreated: (staffData) async {
          final provider = context.read<AcademyProvider>();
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
            showSuccessMessage: false,
          );
        },
      ),
    );
  }
}
