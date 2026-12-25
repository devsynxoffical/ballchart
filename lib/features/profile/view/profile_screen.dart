import 'dart:io';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../viewmodel/profile_viewmodel.dart';
import 'package:ballchart/core/widgets/dialogues/EditAcademyDialog.dart';
import 'package:ballchart/core/widgets/dialogues/CreateTeamDialog.dart';
import 'package:ballchart/core/repositories/profile_repository.dart';
import 'package:ballchart/core/services/api_service.dart';
import 'package:ballchart/core/legal/app_legal_urls.dart';
import 'package:ballchart/core/widgets/delete_account_dialog.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:ballchart/features/player/view/player_detail_screen.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/core/models/user_model.dart';
import 'package:ballchart/features/staff/service/staff_service.dart';
import 'package:ballchart/core/widgets/square_image_crop_screen.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;
  final ApiService _apiService = ApiService();

  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surface;
  static Color get outlineColor => AppColors.textMuted;

  void _showEnrollPlayerDialog(BuildContext context, AcademyProvider provider) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    String selectedTeamId = provider.academy.teams.isNotEmpty ? provider.academy.teams.first.id : '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surfaceHigh,
        title: Text('Enroll New Player', style: TextStyle(color: AppColors.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Player Name',
                labelStyle: TextStyle(color: outlineColor),
                filled: true,
                fillColor: bgColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Email',
                labelStyle: TextStyle(color: outlineColor),
                filled: true,
                fillColor: bgColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedTeamId.isNotEmpty ? selectedTeamId : null,
              decoration: InputDecoration(
                labelText: 'Assign to Team',
                labelStyle: TextStyle(color: outlineColor),
                filled: true,
                fillColor: bgColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              dropdownColor: surfaceHigh,
              items: provider.academy.teams.map((team) {
                return DropdownMenuItem<String>(
                  value: team.id,
                  child: Text(team.name, style: TextStyle(color: AppColors.textPrimary)),
                );
              }).toList(),
              onChanged: (value) {
                selectedTeamId = value ?? '';
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: outlineColor)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isNotEmpty && 
                  emailController.text.trim().isNotEmpty && 
                  selectedTeamId.isNotEmpty) {
                try {
                  await provider.addPlayerToBackend(
                    selectedTeamId,
                    Player(
                      id: provider.nextId('p'),
                      name: nameController.text.trim(),
                      email: emailController.text.trim(),
                      age: 18,
                      position: 'Player',
                    ),
                    email: emailController.text.trim(),
                    password: 'temp123', // You might want to generate a random password
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    AppMessenger.show(
                      context,
                      message: '${nameController.text} enrolled successfully!',
                      kind: AppMessageKind.success,
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    AppMessenger.show(
                      context,
                      message: 'Failed to enroll player: $e',
                      kind: AppMessageKind.error,
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: Text('Enroll', style: TextStyle(color: AppColors.onPrimary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileVm = context.watch<ProfileViewmodel>();
    final user = profileVm.user;

    // For player role, use only the detailed player profile screen.
    if (user != null && user.role == 'player') {
      final player = _resolveCurrentPlayer(context, user);
      return PlayerDetailScreen(player: player, canEdit: true, showHeader: false);
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Consumer<ProfileViewmodel>(
          builder: (context, viewModel, _) {
            if (viewModel.isLoading) return Center(child: CircularProgressIndicator(color: primaryColor));
            final user = viewModel.user;
            if (user == null) return Center(child: Text('Not signed in', style: TextStyle(color: outlineColor)));

            return RefreshIndicator(
              onRefresh: () async {
                await viewModel.loadProfile(forceRefresh: true);
                final u = viewModel.user;
                if (u != null && context.mounted) {
                  context.read<AcademyProvider>().setCurrentUser(u);
                }
              },
              color: primaryColor,
              backgroundColor: AppColors.surfaceAlt,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIdentityHeader(user),
                    const SizedBox(height: 24),
                    if (user.role == 'admin') ...[
                      _buildAcademyActions(context),
                      const SizedBox(height: 20),
                    ],
                    SectionHeader(
                      user.role.contains('coach') ? 'Coach details' : 'Academy details',
                      action: 'Edit',
                      onAction: () => user.role.contains('coach')
                          ? _showEditCoachDialog(context, user)
                          : _showEditProfileDialog(context, user),
                    ),
                    const SizedBox(height: 4),
                    _buildDetails(context, user),
                    const SizedBox(height: 20),
                    const SectionHeader('Appearance'),
                    const SizedBox(height: 4),
                    const ThemeModeSelector(),
                    const SizedBox(height: 20),
                    const SectionHeader('Account'),
                    const SizedBox(height: 4),
                    _buildSystemActions(context),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Player _resolveCurrentPlayer(BuildContext context, dynamic user) {
    final academyProvider = context.read<AcademyProvider>();
    try {
      return academyProvider.academy.teams
          .expand((t) => t.players)
          .firstWhere((p) => p.email == user.email);
    } catch (_) {
      return Player(
        id: user.id,
        name: user.username,
        email: user.email,
        position: (user.position ?? 'Player').toString(),
        age: int.tryParse((user.ageRange ?? '18').toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? 18,
      );
    }
  }

  Widget _buildIdentityHeader(dynamic user) {
    final role = user.role.toString();
    final canEditIdentity = role == 'admin' || role.contains('coach') || role == 'custom';
    final academyProvider = context.watch<AcademyProvider>();
    String? networkAvatar;
    if (role == 'admin') {
      final logo = academyProvider.academy.logoUrl;
      if (logo != null && logo.trim().isNotEmpty) {
        networkAvatar = ApiService.resolveMediaUrl(logo);
      }
      if ((networkAvatar == null || networkAvatar.isEmpty) && user is UserModel) {
        final pic = user.profileImageUrl;
        if (pic != null && pic.trim().isNotEmpty) {
          networkAvatar = ApiService.resolveMediaUrl(pic);
        }
      }
    } else if (user is UserModel) {
      final pic = user.profileImageUrl;
      if (pic != null && pic.trim().isNotEmpty) {
        networkAvatar = ApiService.resolveMediaUrl(pic);
      }
    }
    if (networkAvatar != null && networkAvatar.isEmpty) networkAvatar = null;
    final hasNetworkAvatar = networkAvatar != null &&
        (networkAvatar.startsWith('http://') ||
            networkAvatar.startsWith('https://') ||
            networkAvatar.startsWith('data:'));

    return Column(
      children: [
        Center(
          child: GestureDetector(
            onTap: canEditIdentity ? () => _showProfilePhotoMenu(context, user) : null,
            child: Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [primaryColor, AppColors.primary]),
                  ),
                  child: ClipOval(
                    child: SizedBox(
                      width: 92,
                      height: 92,
                      child: UserAvatar(
                        key: ValueKey(networkAvatar ?? 'avatar-fallback'),
                        name: user.username,
                        imageUrl: hasNetworkAvatar ? networkAvatar : null,
                        size: 92,
                        usePersonIconFallback: true,
                        backgroundColor: bgColor,
                        accentColor: primaryColor,
                      ),
                    ),
                  ),
                ),
                if (canEditIdentity)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: bgColor, width: 3),
                      ),
                      child: Icon(Icons.photo_camera_rounded, size: 14, color: AppColors.onPrimary),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          user.username.toString().displayCase,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          user.role.toString().displayCase,
          style: TextStyle(
            color: outlineColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildAcademyActions(BuildContext context) {
    final provider = context.read<AcademyProvider>();
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showCreateTeamDialog(context, provider),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('New team'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showEnrollPlayerDialog(context, provider),
            icon: const Icon(Icons.person_add_alt_rounded, size: 19),
            label: const Text('Enroll player'),
          ),
        ),
      ],
    );
  }

  Future<void> _showEditAcademyDialog(BuildContext context, AcademyProvider provider) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditAcademyDialog(
        currentName: provider.academy.name,
        currentLogo: provider.academy.logoUrl,
        currentOwner: provider.adminName,
        currentEmail: provider.adminEmail,
      ),
    );
    if (saved == true && context.mounted) {
      await context.read<ProfileViewmodel>().loadProfile(forceRefresh: true);
      await provider.loadAdminOverview(force: true);
      if (!context.mounted) return;
      AppMessenger.show(
        context,
        message: 'Academy profile updated successfully! Use your new email to log in next time.',
        kind: AppMessageKind.success,
      );
    }
  }

  Future<void> _showCreateTeamDialog(BuildContext context, AcademyProvider provider) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CreateTeamDialog(onTeamCreated: (name, tier, color, logo, coachId, assistantId) async {
        await provider.addTeamToBackend(
          Team(
            id: '',
            name: name,
            ageGroup: tier,
            colorValue: color.value,
            logoPath: logo,
            coachStaffId: coachId,
            assistantCoachStaffId: assistantId,
            players: [],
          ),
          showSuccessMessage: false,
        );
      }),
    );
    if (created == true && context.mounted) {
      AppMessenger.show(
        context,
        message: 'Team created successfully!',
        kind: AppMessageKind.success,
      );
    }
  }

  Widget _buildDetails(BuildContext context, dynamic user) {
    final role = user.role.toString();
    final academyProvider = context.watch<AcademyProvider>();
    final academy = academyProvider.academy;
    String orNotSet(dynamic v) {
      final t = (v ?? '').toString().trim();
      return t.isEmpty ? 'Not set' : t;
    }

    if (role == 'admin') {
      void edit() => _showEditProfileDialog(context, user);
      return SettingsGroup(children: [
        SettingsRow(icon: Icons.person_outline_rounded, title: 'Owner', value: orNotSet(user.username), onTap: edit),
        SettingsRow(icon: Icons.mail_outline_rounded, title: 'Email', value: orNotSet(user.email), onTap: edit),
        SettingsRow(
          icon: Icons.shield_outlined,
          title: 'Academy',
          value: orNotSet(academy.name),
          onTap: () => _showEditAcademyDialog(context, academyProvider),
        ),
        SettingsRow(icon: Icons.timeline_rounded, title: 'Experience', value: orNotSet(user.experienceLevel), onTap: edit),
        SettingsRow(icon: Icons.groups_outlined, title: 'Teams', value: '${academy.teams.length}'),
        SettingsRow(icon: Icons.badge_outlined, title: 'Staff', value: '${academy.staff.length}'),
      ]);
    }

    if (role.contains('coach')) {
      void edit() => _showEditCoachDialog(context, user);
      final achievements = user.achievements is List ? (user.achievements as List).length : 0;
      return SettingsGroup(children: [
        SettingsRow(icon: Icons.mail_outline_rounded, title: 'Email', value: orNotSet(user.email)),
        SettingsRow(icon: Icons.timeline_rounded, title: 'Experience', value: orNotSet(user.experienceLevel), onTap: edit),
        SettingsRow(icon: Icons.groups_outlined, title: 'Teams', value: _assignedTeamsDisplay(user, academyProvider), onTap: edit),
        SettingsRow(icon: Icons.emoji_events_outlined, title: 'Achievements', value: '$achievements', onTap: edit),
        SettingsRow(icon: Icons.notes_rounded, title: 'Notes', value: orNotSet(user.additionalInfo), onTap: edit),
      ]);
    }

    return SettingsGroup(children: [
      SettingsRow(icon: Icons.mail_outline_rounded, title: 'Email', value: orNotSet(user.email)),
      SettingsRow(icon: Icons.sports_basketball_outlined, title: 'Position', value: orNotSet(user.position)),
      SettingsRow(icon: Icons.cake_outlined, title: 'Age group', value: orNotSet(user.ageRange)),
    ]);
  }

  String _assignedTeamsDisplay(dynamic user, AcademyProvider academyProvider) {
    final ids = user is UserModel
        ? (user.assignedTeamIds ?? user.assignedTeams ?? const <String>[])
        : (user.assignedTeamIds is List
            ? List<String>.from(user.assignedTeamIds as List)
            : (user.assignedTeams is List ? List<String>.from(user.assignedTeams as List) : const <String>[]));
    if (ids.isEmpty) return 'None';

    final dashboard = academyProvider.coachDashboard;
    final rawTeams = dashboard?['allTeams'] as List? ?? dashboard?['teams'] as List? ?? academyProvider.academy.teams;
    final names = <String>[];
    for (final id in ids) {
      final match = rawTeams.cast<dynamic>().where((t) {
        if (t is Team) return t.id == id;
        if (t is Map) return (t['_id'] ?? t['id'] ?? '').toString() == id;
        return false;
      }).toList();
      if (match.isNotEmpty) {
        final t = match.first;
        names.add(t is Team ? t.name : (t as Map)['name']?.toString() ?? id);
      } else {
        names.add(id);
      }
    }
    return names.join(', ');
  }

  void _showEditCoachDialog(BuildContext context, dynamic user) async {
    final academyProvider = context.read<AcademyProvider>();
    await academyProvider.loadCoachDashboard(force: true);

    final expController = TextEditingController(text: (user.experienceLevel ?? '').toString());
    final sportsController = TextEditingController(text: ((user.sports as List?) ?? const []).join(', '));
    final achievementsController = TextEditingController(text: ((user.achievements as List?) ?? const []).join(', '));
    final infoController = TextEditingController(text: (user.additionalInfo ?? '').toString());

    final initialIds = user is UserModel
        ? Set<String>.from(user.assignedTeamIds ?? user.assignedTeams ?? const <String>[])
        : Set<String>.from(
            user.assignedTeamIds is List
                ? user.assignedTeamIds as List
                : (user.assignedTeams is List ? user.assignedTeams as List : const <String>[]),
          );

    final dashboard = academyProvider.coachDashboard;
    final academyTeams = (dashboard?['allTeams'] as List? ?? dashboard?['teams'] as List? ?? [])
        .map((t) => Map<String, dynamic>.from(t as Map))
        .toList();

    if (!context.mounted) return;

    final selectedTeamIds = Set<String>.from(initialIds);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: surfaceHigh,
          title: Text('Edit Coach Details', style: TextStyle(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildEditField(expController, 'Experience level'),
                const SizedBox(height: 12),
                _buildEditField(sportsController, 'Sports (comma separated)'),
                const SizedBox(height: 12),
                _buildEditField(achievementsController, 'Achievements (comma separated)'),
                const SizedBox(height: 12),
                _buildEditField(infoController, 'Additional information'),
                const SizedBox(height: 16),
                Text('Assigned teams', style: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
                const SizedBox(height: 8),
                if (academyTeams.isEmpty)
                  Text('No academy teams available yet.', style: TextStyle(color: outlineColor, fontSize: 12))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: academyTeams.map((team) {
                      final id = (team['_id'] ?? team['id'] ?? '').toString();
                      final name = (team['name'] ?? 'Team').toString();
                      final selected = selectedTeamIds.contains(id);
                      return FilterChip(
                        label: Text(name),
                        selected: selected,
                        onSelected: (v) => setDialogState(() {
                          if (v) {
                            selectedTeamIds.add(id);
                          } else {
                            selectedTeamIds.remove(id);
                          }
                        }),
                        selectedColor: primaryColor.withOpacity(0.35),
                        checkmarkColor: primaryColor,
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: outlineColor))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () async {
                final repo = ProfileRepository();
                await repo.completeProfile({
                  'experienceLevel': expController.text.trim(),
                  'sports': sportsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                  'achievements': achievementsController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                  'additionalInfo': infoController.text.trim(),
                  'assignedTeamIds': selectedTeamIds.toList(),
                });
                if (context.mounted) {
                  Navigator.pop(ctx);
                  await context.read<ProfileViewmodel>().loadProfile(forceRefresh: true);
                  await context.read<AcademyProvider>().loadCoachDashboard(force: true);
                  if (context.mounted) {
                    AppMessenger.show(
                      context,
                      message: 'Coach profile updated',
                      kind: AppMessageKind.success,
                    );
                  }
                }
              },
              child: Text('Save', style: TextStyle(color: AppColors.onPrimary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      style: TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: outlineColor),
        filled: true,
        fillColor: bgColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _showProfilePhotoMenu(BuildContext context, dynamic user) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: surfaceHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: outlineColor.withOpacity(0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: primaryColor),
              title: Text('Change profile photo', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () => Navigator.pop(ctx, 'photo'),
            ),
            ListTile(
              leading: Icon(Icons.edit_outlined, color: primaryColor),
              title: Text('Edit name, email & details', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'photo') {
      await _pickAndSaveProfilePhoto(context, user);
    } else if (choice == 'edit') {
      await _showEditProfileDialog(context, user);
    }
  }

  Future<void> _pickAndSaveProfilePhoto(BuildContext context, dynamic user) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (file == null || !context.mounted) return;
    final cropped = await Navigator.of(context).push<File>(
      MaterialPageRoute(
        builder: (_) => SquareImageCropScreen(imageFile: File(file.path)),
      ),
    );
    if (cropped == null || !context.mounted) return;
    try {
      final staff = StaffService();
      final url = await staff.uploadImage(cropped);
      if (url == null || url.isEmpty) {
        throw Exception('Upload returned no URL');
      }
      final resolved = ApiService.resolveMediaUrl(url);
      final repo = ProfileRepository();
      final payload = <String, dynamic>{};
      final r = user.role.toString().toLowerCase();
      if (r == 'admin') {
        payload['logoUrl'] = url;
      } else if (r.contains('coach') || r == 'custom') {
        // Backend stores both keys for coach/custom staff.
        payload['profilePic'] = url;
        payload['profileImageUrl'] = url;
      } else if (r == 'player') {
        payload['profileImageUrl'] = url;
        payload['profilePic'] = url;
      } else {
        payload['profilePic'] = url;
        payload['profileImageUrl'] = url;
      }
      final updated = await repo.completeProfile(payload);
      if (!context.mounted) return;

      // Prefer server user, but keep the uploaded URL if response omitted it.
      final withPhoto = (updated.profileImageUrl == null || updated.profileImageUrl!.trim().isEmpty)
          ? updated.copyWith(profileImageUrl: resolved.isNotEmpty ? resolved : url)
          : updated;

      context.read<ProfileViewmodel>().setUser(withPhoto);
      context.read<AcademyProvider>().setCurrentUser(withPhoto);

      if (r == 'admin') {
        await context.read<AcademyProvider>().loadAdminOverview(force: true);
      } else if (r.contains('coach') || r == 'custom') {
        await context.read<AcademyProvider>().loadCoachDashboard(force: true);
      } else if (r == 'player') {
        await context.read<AcademyProvider>().loadPlayerDashboard(force: true);
      }
      if (!context.mounted) return;
      AppMessenger.show(
        context,
        message: 'Profile photo updated',
        kind: AppMessageKind.success,
      );
    } catch (e) {
      if (context.mounted) {
        AppMessenger.show(
          context,
          message: 'Could not update photo: $e',
          kind: AppMessageKind.error,
        );
      }
    }
  }

  Future<void> _showEditProfileDialog(BuildContext context, dynamic user) async {
    final academyProvider = context.read<AcademyProvider>();
    String initialImg = '';
    if (user is UserModel) {
      if (user.role == 'admin') {
        initialImg = academyProvider.academy.logoUrl?.trim() ?? '';
      } else {
        initialImg = user.profileImageUrl?.trim() ?? '';
      }
    }
    final nameController = TextEditingController(text: user.username.toString());
    final emailController = TextEditingController(text: user.email.toString());
    final experienceController = TextEditingController(text: (user.experienceLevel ?? '').toString());
    final profileImageController = TextEditingController(text: initialImg);

    Future<void> pickAndUploadImage(StateSetter setDialogState) async {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (file == null) return;
      final uploaded = await _apiService.uploadFile('/upload/image', File(file.path));
      final url = uploaded['url']?.toString() ?? '';
      if (url.isNotEmpty) {
        setDialogState(() => profileImageController.text = url);
      }
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: surfaceHigh,
          title: Text('Edit Profile', style: TextStyle(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              children: [
                _buildEditField(nameController, 'Name'),
                const SizedBox(height: 12),
                _buildEditField(emailController, 'Email'),
                const SizedBox(height: 12),
                _buildEditField(experienceController, 'Experience level'),
                const SizedBox(height: 12),
                _buildEditField(profileImageController, 'Profile image URL'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => pickAndUploadImage(setDialogState),
                    icon: Icon(Icons.upload_file, color: primaryColor),
                    label: Text('Upload New Picture', style: TextStyle(color: primaryColor)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: outlineColor))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () async {
                final email = emailController.text.trim().toLowerCase();
                if (nameController.text.trim().isEmpty || email.isEmpty) {
                  AppMessenger.show(
                    context,
                    message: 'Name and email are required',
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
                try {
                  final repo = ProfileRepository();
                  final payload = <String, dynamic>{
                    'username': nameController.text.trim(),
                    'email': email,
                    'experienceLevel': experienceController.text.trim(),
                  };
                  final img = profileImageController.text.trim();
                  if (img.isNotEmpty) {
                    final r = user.role.toString().toLowerCase();
                    if (r == 'admin') {
                      payload['logoUrl'] = img;
                    } else if (r.contains('coach') || r == 'custom') {
                      payload['profilePic'] = img;
                      payload['profileImageUrl'] = img;
                    } else if (r == 'player') {
                      payload['profileImageUrl'] = img;
                      payload['profilePic'] = img;
                    } else {
                      payload['profilePic'] = img;
                      payload['profileImageUrl'] = img;
                    }
                  }
                  final updated = await repo.completeProfile(payload);
                  if (!context.mounted) return;
                  final resolvedImg = img.isEmpty ? null : ApiService.resolveMediaUrl(img);
                  final withPhoto = (updated.profileImageUrl == null || updated.profileImageUrl!.trim().isEmpty) &&
                          resolvedImg != null &&
                          resolvedImg.isNotEmpty
                      ? updated.copyWith(profileImageUrl: resolvedImg)
                      : updated;
                  context.read<ProfileViewmodel>().setUser(withPhoto);
                  context.read<AcademyProvider>().setCurrentUser(withPhoto);
                  final r = user.role.toString().toLowerCase();
                  if (r == 'admin') {
                    final academy = context.read<AcademyProvider>();
                    academy.updateAcademyProfile(
                      academyName: academy.academy.name,
                      logoUrl: img.isNotEmpty ? img : academy.academy.logoUrl,
                      ownerName: nameController.text.trim(),
                      ownerEmail: email,
                    );
                    await academy.loadAdminOverview(force: true);
                  } else if (r.contains('coach') || r == 'custom') {
                    await context.read<AcademyProvider>().loadCoachDashboard(force: true);
                  } else if (r == 'player') {
                    await context.read<AcademyProvider>().loadPlayerDashboard(force: true);
                  }
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  final emailChanged = email != user.email.toString().toLowerCase().trim();
                  AppMessenger.show(
                    context,
                    message: emailChanged
                        ? 'Profile updated! Next login use: $email'
                        : 'Profile updated successfully!',
                    kind: AppMessageKind.success,
                  );
                } catch (e) {
                  if (context.mounted) {
                    AppMessenger.show(
                      context,
                      message: e.toString().replaceAll('Exception: ', ''),
                      kind: AppMessageKind.error,
                    );
                  }
                }
              },
              child: Text('Save', style: TextStyle(color: AppColors.onPrimary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemActions(BuildContext context) {
    return Column(
      children: [
        SettingsGroup(children: [
          SettingsRow(
            icon: Icons.lock_outline_rounded,
            title: 'Change password',
            onTap: () => _showChangePasswordDialog(context),
          ),
          SettingsRow(
            icon: Icons.logout_rounded,
            title: 'Log out',
            onTap: () => Provider.of<AuthViewmodel>(context, listen: false).logout(context),
          ),
        ]),
        const SizedBox(height: 12),
        SettingsGroup(children: [
          SettingsRow(
            icon: Icons.delete_outline_rounded,
            title: 'Delete account',
            destructive: true,
            onTap: () => showDeleteAccountDialog(context),
          ),
        ]),
        const SizedBox(height: 16),
        Center(child: AppLegalUrls.inlineTextButtons(context)),
      ],
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var obscureOld = true;
    var obscureNew = true;
    var obscureConfirm = true;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> submit() async {
            final oldPw = oldCtrl.text;
            final newPw = newCtrl.text.trim();
            final confirm = confirmCtrl.text.trim();
            if (oldPw.isEmpty || newPw.isEmpty || confirm.isEmpty) {
              AppMessenger.show(ctx, message: 'Fill all password fields', kind: AppMessageKind.warning);
              return;
            }
            if (newPw.length < 6) {
              AppMessenger.show(ctx, message: 'New password must be at least 6 characters', kind: AppMessageKind.warning);
              return;
            }
            if (newPw != confirm) {
              AppMessenger.show(ctx, message: 'New passwords do not match', kind: AppMessageKind.warning);
              return;
            }
            setDialogState(() => saving = true);
            try {
              await ProfileRepository().changePassword(oldPassword: oldPw, newPassword: newPw);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!context.mounted) return;
              AppMessenger.show(
                context,
                message: 'Password updated successfully! Use it on your next login.',
                kind: AppMessageKind.success,
              );
            } catch (e) {
              if (ctx.mounted) {
                setDialogState(() => saving = false);
                AppMessenger.show(
                  ctx,
                  message: e.toString().replaceAll('Exception: ', ''),
                  kind: AppMessageKind.error,
                );
              }
            }
          }

          Widget field({
            required String label,
            required TextEditingController controller,
            required bool obscure,
            required VoidCallback onToggle,
          }) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  obscureText: obscure,
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: bgColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    suffixIcon: IconButton(
                      icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: outlineColor, size: 18),
                      onPressed: onToggle,
                    ),
                  ),
                ),
              ],
            );
          }

          return AlertDialog(
            backgroundColor: surfaceHigh,
            title: Text('Change Password', style: TextStyle(color: AppColors.textPrimary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  field(
                    label: 'Current password',
                    controller: oldCtrl,
                    obscure: obscureOld,
                    onToggle: () => setDialogState(() => obscureOld = !obscureOld),
                  ),
                  const SizedBox(height: 16),
                  field(
                    label: 'New password',
                    controller: newCtrl,
                    obscure: obscureNew,
                    onToggle: () => setDialogState(() => obscureNew = !obscureNew),
                  ),
                  const SizedBox(height: 16),
                  field(
                    label: 'Confirm new password',
                    controller: confirmCtrl,
                    obscure: obscureConfirm,
                    onToggle: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: outlineColor)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                onPressed: saving ? null : submit,
                child: saving
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
                    : Text('Update', style: TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w600)),
              ),
            ],
          );
        },
      ),
    );

    oldCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

}
