import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/widgets/app_exit_scope.dart';
import 'package:ballchart/core/widgets/dialogues/CreateTeamDialog.dart';
import 'package:ballchart/core/widgets/dialogues/CreateStaffDialog.dart';
import 'package:ballchart/core/widgets/inbox_header_icons.dart';
import 'package:ballchart/core/widgets/permission_wrapper.dart';
import 'package:ballchart/features/auth/viewmodel/auth_viewmodel.dart';
import 'package:ballchart/features/inbox/viewmodel/inbox_viewmodel.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/features/staff/view/staff_list_screen.dart';
import 'package:ballchart/features/profile/view/profile_screen.dart';
import 'package:ballchart/features/profile/viewmodel/profile_viewmodel.dart';
import 'package:ballchart/features/player/view/player_detail_screen.dart';
import 'package:ballchart/features/coach/team_details/view/team_detail_screen.dart';
import 'package:ballchart/features/court_timer/view/court_timer_screen.dart';

String _teamDivisionLabel(String ageGroup) {
  final raw = ageGroup.trim().toUpperCase().replaceAll('U-', 'U').replaceAll(' ', '');
  if (raw.isEmpty || raw == 'OPEN') return 'Open Division';
  return '$raw Division';
}

class AcademyDashboardScreen extends StatefulWidget {
  const AcademyDashboardScreen({super.key});

  @override
  State<AcademyDashboardScreen> createState() => _AcademyDashboardScreenState();
}

class _AcademyDashboardScreenState extends State<AcademyDashboardScreen> {
  int _currentTab = 0;
  AcademyProvider? _academyProvider;

  // BallChart Redesign Tokens
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surfaceAlt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncAcademyUserFromProfile();
      if (mounted) context.read<InboxViewModel>().start();
      // Load data with error handling
      _loadDataWithRetry();
      
      // Listen to provider changes for error/success messages
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _academyProvider = context.read<AcademyProvider>();
        _academyProvider!.addListener(_onProviderChanged);
      });
    });
  }

  /// Session restore (e.g. via Splash) can leave [AcademyProvider.currentUser] null; permissions stay false.
  void _syncAcademyUserFromProfile() {
    if (!mounted) return;
    final profileUser = context.read<ProfileViewmodel>().user;
    final academy = context.read<AcademyProvider>();
    if (profileUser != null && academy.currentUser == null) {
      academy.setCurrentUser(profileUser);
    }
  }

  void _onProviderChanged() {
    if (!mounted) return;
    
    final provider = context.read<AcademyProvider>();
    
    // Show error message if exists
    if (provider.error != null) {
      final msg = provider.error!;
      provider.clearError();
      AppMessenger.show(
        context,
        message: msg,
        kind: AppMessageKind.error,
      );
    }
    
    // Show success message if exists (single popup — AppMessenger dedupes stacks)
    if (provider.successMessage != null) {
      final msg = provider.successMessage!;
      provider.clearSuccessMessage();
      AppMessenger.show(
        context,
        message: msg,
        kind: AppMessageKind.success,
      );
    }
  }

  @override
  void dispose() {
    _academyProvider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        await context.read<AcademyProvider>().loadAdminOverview();
        break; // Success, exit retry loop
      } catch (e) {
        if (i == retryCount - 1) {
          // Last retry failed, show error
          if (mounted) {
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load academy data: ${e.toString().replaceAll('Exception: ', '')}'),
                backgroundColor: AppColors.danger,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Retry',
                  textColor: AppColors.textPrimary,
                  onPressed: () => _loadDataWithRetry(),
                ),
              ),
            );
          }
        } else {
          // Wait before retrying
          await Future.delayed(Duration(milliseconds: 1000 * (i + 1)));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppExitScope(
      onBack: () async {
        if (_currentTab != 0) {
          if (mounted) setState(() => _currentTab = 0);
          return true;
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: _buildTopAppBar(),
        body: Consumer<AcademyProvider>(
          builder: (context, provider, _) {
            final body = _buildBody(provider);
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey<int>(_currentTab),
                child: body,
              ),
            );
          },
        ),
        bottomNavigationBar: _buildModernBottomNav(),
      ),
    );
  }

  PreferredSizeWidget _buildTopAppBar() {
    final academy = context.watch<AcademyProvider>().academy;
    final name = academy.name.trim();
    return AppShellHeader(
      title: name.isEmpty ? 'BallChart Pro' : name,
      subtitle: 'Academy admin',
      imageUrl: academy.logoUrl,
    );
  }

  Widget _buildBody(AcademyProvider provider) {
    // Only block the whole screen until the first admin overview succeeds. Mutations (create team,
    // staff, etc.) and refreshes still set [isLoading] but must not hide Tactical Actions.
    if (provider.isLoading && !provider.hasLoadedAdminOverview) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: primaryColor),
            SizedBox(height: 16),
            Text('Loading Academy Data...', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    if (provider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: AppColors.danger, size: 64),
              const SizedBox(height: 16),
              Text(
                'Error Loading Data',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                provider.error!,
                style: TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => _loadDataWithRetry(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: AppColors.onPrimary,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    switch (_currentTab) {
      case 0: return _buildDashboard(provider);
      case 1: return _buildTeamsSection(provider);
      case 2: return _buildStaffSection(provider);
      case 3: return const CourtTimerScreen();
      case 4: return _buildProfileSection(provider);
      default: return _buildDashboard(provider);
    }
  }

  Widget _buildDashboard(AcademyProvider provider) {
    final totalPlayers = provider.academy.teams.fold<int>(0, (sum, team) => sum + team.players.length);

    return RefreshIndicator(
      onRefresh: () => provider.loadAdminOverview(force: true),
      color: primaryColor,
      backgroundColor: surfaceHigh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 24),
        children: [
          const PageTitle('Overview'),
          const SizedBox(height: 16),
          StatStrip([
            ('${provider.academy.teams.length}', 'Teams'),
            ('$totalPlayers', 'Players'),
            ('${provider.academy.staff.length}', 'Staff'),
          ]),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: PermissionWrapper(
                  permission: 'createTeam',
                  child: ElevatedButton.icon(
                    onPressed: () => _showCreateTeamDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add team'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PermissionWrapper(
                  permission: 'manageStaff',
                  child: OutlinedButton.icon(
                    onPressed: () => _showInviteStaffDialog(context),
                    icon: const Icon(Icons.person_add_alt_rounded, size: 19),
                    label: const Text('Invite staff'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            'Teams',
            action: provider.academy.teams.length > 3 ? 'View all' : null,
            onAction: () => setState(() => _currentTab = 1),
          ),
          const SizedBox(height: 4),
          if (provider.academy.teams.isEmpty)
            const EmptyCard(
              icon: Icons.groups_rounded,
              title: 'Create your first team',
              message: 'Add a team, then assign a coach and enroll players.',
            )
          else
            for (final team in provider.academy.teams.take(3)) ...[
              _buildTeamRow(team),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 14),
          const SectionHeader('Top scorer'),
          const SizedBox(height: 4),
          _buildTopScorer(provider),
        ],
      ),
    );
  }

  Widget _buildTeamRow(Team team) {
    final color = Color(team.colorValue);
    final count = team.players.length;
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeamDetailScreen(teamId: team.id, teamName: team.name),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
            child: Text(
              team.name.isNotEmpty ? team.name[0].toUpperCase() : 'T',
              style: TextStyle(
                color: color.computeLuminance() > 0.55 ? Colors.black : Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 1),
                Text(
                  '${_teamDivisionLabel(team.ageGroup)}, $count ${count == 1 ? 'player' : 'players'}',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }

  Widget _buildTopScorer(AcademyProvider provider) {
    Player? top;
    var teamName = '';
    for (final team in provider.academy.teams) {
      for (final player in team.players) {
        if (player.points > (top?.points ?? 0)) {
          top = player;
          teamName = team.name;
        }
      }
    }
    final player = top;
    if (player == null) {
      return const EmptyCard(
        icon: Icons.emoji_events_rounded,
        title: 'No scores yet',
        message: 'The leading scorer shows here once games are recorded.',
      );
    }
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PlayerDetailScreen(player: player)),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          UserAvatar(name: player.name, imageUrl: player.profileImageUrl, size: 46),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name.displayCase,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${player.position}, $teamName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            '${player.points} pts',
            style: TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildModernBottomNav() {
    return AppNavBar(
      currentIndex: _currentTab,
      onSelected: (index) {
        if (_currentTab != index) setState(() => _currentTab = index);
      },
      destinations: const [
        AppNavDestination(Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Overview'),
        AppNavDestination(Icons.groups_outlined, Icons.groups_rounded, 'Teams'),
        AppNavDestination(Icons.badge_outlined, Icons.badge_rounded, 'Staff'),
        AppNavDestination(Icons.timer_outlined, Icons.timer_rounded, 'Clock'),
        AppNavDestination(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
      ],
    );
  }

  Future<void> _showCreateTeamDialog(BuildContext context) async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CreateTeamDialog(
        onTeamCreated: (name, age, color, logoPath, coachId, assistantId) async {
          final provider = context.read<AcademyProvider>();
          await provider.addTeamToBackend(
            Team(
              id: provider.nextId('t'),
              name: name,
              players: const [],
              ageGroup: age,
              colorValue: color.value,
              logoPath: logoPath,
              coachStaffId: coachId,
              assistantCoachStaffId: assistantId,
            ),
            showSuccessMessage: false,
          );
        },
      ),
    );
    if (created == true && mounted) {
      AppMessenger.show(
        context,
        message: 'Squad initialized successfully!',
        kind: AppMessageKind.success,
      );
    }
  }

  Future<void> _showInviteStaffDialog(BuildContext context) async {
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

  Widget _buildTeamsSection(AcademyProvider provider) {
    final teams = provider.academy.teams;
    return RefreshIndicator(
      onRefresh: () => provider.loadAdminOverview(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 24),
        children: [
          PageTitle(
            'Teams',
            subtitle: '${teams.length} in your academy',
            trailing: PermissionWrapper(
              permission: 'createTeam',
              child: ElevatedButton.icon(
                onPressed: () => _showCreateTeamDialog(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add'),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (teams.isEmpty)
            const EmptyCard(
              icon: Icons.groups_rounded,
              title: 'No teams yet',
              message: 'Teams you add appear here with their players and coaches.',
            ),
          for (final team in teams) ...[
            _buildTeamRow(team),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildStaffSection(AcademyProvider provider) => const StaffListScreen();
  Widget _buildProfileSection(AcademyProvider provider) => const ProfileScreen();
}
