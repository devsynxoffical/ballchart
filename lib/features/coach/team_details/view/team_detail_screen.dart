import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/widgets/inbox_header_icons.dart';
import 'dart:convert';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/features/player/view/player_detail_screen.dart';
import 'package:ballchart/core/widgets/dialogues/CreatePlayerDialog.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/core/services/api_service.dart';
import '../../../../core/models/local_academy_models.dart';

String _formatDivisionLabel(String ageGroup) {
  final raw = ageGroup.trim().toUpperCase().replaceAll('U-', 'U').replaceAll(' ', '');
  if (raw.isEmpty || raw == 'OPEN') return 'Open Division';
  return '$raw Division';
}

class TeamDetailScreen extends StatefulWidget {
  final String teamName;
  final String? teamId;

  const TeamDetailScreen({super.key, required this.teamName, this.teamId});

  @override
  State<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _AcademyTheme {
  // BallChart Redesign Tokens - Same as Admin Panel
  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceContainer => AppColors.surface;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get primaryContainer => AppColors.primary;
  static Color get surfaceDim => AppColors.bg;
  static Color get outline => AppColors.textMuted;

  static const String headlineFont = 'Space Grotesk';
  static const String bodyFont = 'Inter';
}

class _TeamDetailScreenState extends State<TeamDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Load fresh data when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataWithRetry();
    });
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        final provider = Provider.of<AcademyProvider>(context, listen: false);
        if (provider.currentUser?.role == 'admin') {
          await provider.loadAdminOverview(force: true);
        } else if (['coach', 'assistant_coach', 'head_coach'].contains(provider.currentUser?.role)) {
          await provider.loadCoachDashboard(force: true);
        }
        break; // Success, exit retry loop
      } catch (e) {
        if (i == retryCount - 1) {
          // Last retry failed, show error
          if (mounted) {
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load team data: ${e.toString()}'),
                backgroundColor: AppColors.danger,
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

  static String? _refId(dynamic v) {
    if (v == null) return null;
    if (v is Map) return v['_id']?.toString();
    return v.toString();
  }

  Player _playerFromCoachMap(Map<String, dynamic> p) {
    final stats = (p['stats'] is Map) ? Map<String, dynamic>.from(p['stats'] as Map) : <String, dynamic>{};
    final ageText = (p['ageRange'] ?? p['age'] ?? '16').toString();
    final age = int.tryParse(RegExp(r'\d+').firstMatch(ageText)?.group(0) ?? '16') ?? 16;
    return Player(
      id: (p['_id'] ?? p['id'] ?? '').toString(),
      name: (p['username'] ?? p['name'] ?? 'Unknown Player').toString(),
      email: (p['email'] ?? p['loginEmail'] ?? (p['user'] is Map ? p['user']['email']?.toString() : null) ?? '').toString(),
      position: (p['position'] ?? 'Player').toString(),
      age: age,
      matchesPlayed: (stats['matchesPlayed'] as num?)?.toInt() ?? 0,
      wins: (stats['wins'] as num?)?.toInt() ?? 0,
      points: (stats['points'] as num?)?.toInt() ?? 0,
      tempPassword: p['tempPassword']?.toString() ??
          p['password']?.toString() ??
          (p['credentials'] is Map ? p['credentials']['tempPassword']?.toString() : null),
      height: p['height']?.toString() ?? 'N/A',
      weight: p['weight']?.toString() ?? 'N/A',
      wingspan: p['wingspan']?.toString() ?? 'N/A',
      classYear: p['classYear']?.toString() ?? 'N/A',
      isEliteProspect: p['isEliteProspect'] as bool? ?? false,
      profileImageUrl: () {
        final raw = (p['profileImageUrl'] ?? p['profilePic'])?.toString().trim();
        if (raw == null || raw.isEmpty) return null;
        final u = ApiService.resolveMediaUrl(raw);
        return u.isEmpty ? null : u;
      }(),
    );
  }

  Team? _teamFromDashboardMap(Map<String, dynamic> teamData) {
    final id = teamData['_id']?.toString() ?? teamData['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final players = <Player>[];
    for (final p in (teamData['players'] as List? ?? [])) {
      if (p is Map) {
        final pl = _playerFromCoachMap(Map<String, dynamic>.from(p));
        if (pl.id.isNotEmpty) players.add(pl);
      }
    }
    final cv = teamData['colorValue'];
    return Team(
      id: id,
      name: teamData['name']?.toString() ?? widget.teamName,
      ageGroup: teamData['ageGroup']?.toString() ?? 'Open',
      colorValue: cv is int ? cv : 0xFFFDB927,
      logoPath: teamData['logoPath']?.toString(),
      players: players,
      coachStaffId: _refId(teamData['coachStaffId']),
      assistantCoachStaffId: _refId(teamData['assistantCoachStaffId']),
    );
  }

  /// Coach dashboard row if present, else academy [Team], plus optional raw map for populated staff names.
  (Team, Map<String, dynamic>?)? _resolveTeam(AcademyProvider provider) {
    if (provider.coachDashboard != null) {
      final teams = (provider.coachDashboard!['teams'] as List? ?? [])
          .map((e) => e is Map ? Map<String, dynamic>.from(e as Map) : <String, dynamic>{})
          .where((m) => m.isNotEmpty)
          .toList();

      Map<String, dynamic>? teamData;
      if (widget.teamId != null && widget.teamId!.isNotEmpty) {
        for (final t in teams) {
          if (t['_id']?.toString() == widget.teamId) {
            teamData = t;
            break;
          }
        }
      }
      teamData ??= () {
        try {
          return teams.firstWhere(
            (t) => (t['name']?.toString().toLowerCase() ?? '') == widget.teamName.toLowerCase(),
          );
        } catch (_) {
          return null;
        }
      }();

      if (teamData != null) {
        final team = _teamFromDashboardMap(teamData);
        if (team != null) return (team, teamData);
      }
    }

    try {
      final t = provider.academy.teams.firstWhere((x) {
        if (widget.teamId != null && widget.teamId!.isNotEmpty) return x.id == widget.teamId;
        return x.name.toLowerCase() == widget.teamName.toLowerCase();
      });
      if (t.id.isEmpty) return null;
      return (t, null);
    } catch (_) {
      return null;
    }
  }

  String _leadDisplayName(AcademyProvider provider, Map<String, dynamic>? raw, String key, String? staffId) {
    if (raw != null) {
      final v = raw[key];
      if (v is Map && (v['username'] != null)) return v['username'].toString();
    }
    if (staffId != null && staffId.isNotEmpty) {
      return provider.getStaffById(staffId)?.name ?? 'Not assigned';
    }
    return 'Not assigned';
  }

  /// Resolved photo URL for command staff (dashboard populated staff or local academy.staff).
  String? _leadProfilePicUrl(AcademyProvider provider, Map<String, dynamic>? raw, String key, String? staffId) {
    if (raw != null) {
      final v = raw[key];
      if (v is Map) {
        final pic = v['profilePic'] ?? v['profileImageUrl'];
        if (pic != null && pic.toString().trim().isNotEmpty) {
          final u = ApiService.resolveMediaUrl(pic.toString());
          return u.isEmpty ? null : u;
        }
      }
    }
    final staff = provider.getStaffById(staffId);
    final pic = staff?.profilePic?.trim();
    if (pic != null && pic.isNotEmpty) {
      final u = ApiService.resolveMediaUrl(pic);
      return u.isEmpty ? null : u;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AcademyTheme.bgColor,
      body: Consumer<AcademyProvider>(
        builder: (context, provider, _) {
          final resolved = _resolveTeam(provider);
          if (resolved == null) {
            return Center(child: Text('Team not found', style: TextStyle(color: AppColors.textPrimary)));
          }
          final team = resolved.$1;
          final teamRaw = resolved.$2;
          final canAssignLeads = provider.currentUser?.role == 'admin';

          final teamColor = Color(team.colorValue);
          final coachName = _leadDisplayName(provider, teamRaw, 'coachStaffId', team.coachStaffId);
          final asstName = _leadDisplayName(provider, teamRaw, 'assistantCoachStaffId', team.assistantCoachStaffId);
          final coachPic = _leadProfilePicUrl(provider, teamRaw, 'coachStaffId', team.coachStaffId);
          final asstPic = _leadProfilePicUrl(provider, teamRaw, 'assistantCoachStaffId', team.assistantCoachStaffId);

          return RefreshIndicator(
            onRefresh: () => _loadDataWithRetry(),
            color: _AcademyTheme.primaryContainer,
            backgroundColor: _AcademyTheme.surfaceHigh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                _buildSliverAppBar(teamColor),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _buildTeamIdentity(teamColor, team, provider),
                        const SizedBox(height: 20),
                        _buildStatsMetrics(team.players),
                        const SizedBox(height: 24),
                        _buildActiveRoster(team.players, team.id),
                        const SizedBox(height: 24),
                        _buildCommandStaff(
                          coachName,
                          asstName,
                          coachPic,
                          asstPic,
                          team.id,
                          team.coachStaffId,
                          team.assistantCoachStaffId,
                          teamColor,
                          canAssignLeads,
                        ),
                        const SizedBox(height: 24),
                        _buildBattleLog(teamColor, provider.academy.battles, team.players),
                        const SizedBox(height: 96),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Consumer<AcademyProvider>(
        builder: (context, provider, _) {
          final resolved = _resolveTeam(provider);
          if (resolved == null) return const SizedBox.shrink();
          final team = resolved.$1;
          return FloatingActionButton(
            heroTag: 'team_detail_add_player_fab',
            onPressed: () => _showAddPlayerDialog(context, team.id),
            backgroundColor: AppColors.primary,
            tooltip: 'Add player',
            child: Icon(Icons.person_add_rounded, color: AppColors.onPrimary),
          );
        },
      ),
    );
  }

  Widget _buildSliverAppBar(Color teamColor) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: AppColors.bg,
      title: const Text('Team'),
      actions: [
        NotificationBellButton(iconColor: AppColors.textPrimary),
        const SizedBox(width: 8),
      ],
    );
  }

  Future<void> _pickAndUpdateTeamLogo(Team team, AcademyProvider provider) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    final updated = Team(
      id: team.id,
      name: team.name,
      ageGroup: team.ageGroup,
      colorValue: team.colorValue,
      logoPath: dataUri,
      players: team.players,
      coachStaffId: team.coachStaffId,
      assistantCoachStaffId: team.assistantCoachStaffId,
    );
    await provider.updateTeamInBackend(updated);
    if (mounted) {
      AppMessenger.showSnackBar(context, 
        SnackBar(content: Text('Team photo updated'), backgroundColor: _AcademyTheme.primaryColor),
      );
    }
  }

  Widget _buildTeamIdentity(Color teamColor, Team team, AcademyProvider provider) {
    final ageGroup = team.ageGroup;
    final logoPath = team.logoPath;
    final name = widget.teamName.trim();
    final initial = Container(
      width: 72,
      height: 72,
      color: teamColor,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? 'T' : name[0].toUpperCase(),
        style: TextStyle(color: AppColors.onPrimary, fontSize: 32, fontWeight: FontWeight.w700),
      ),
    );
    Widget logo;
    if (logoPath != null && logoPath.startsWith('data:')) {
      logo = Image.memory(base64Decode(logoPath.split(',').last), fit: BoxFit.cover, width: 72, height: 72);
    } else if (logoPath != null && logoPath.isNotEmpty) {
      final url = ApiService.resolveMediaUrl(logoPath);
      logo = url.isEmpty
          ? initial
          : Image.network(
              url,
              fit: BoxFit.cover,
              width: 72,
              height: 72,
              errorBuilder: (_, __, ___) => initial,
            );
    } else {
      logo = initial;
    }

    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Change team photo',
          child: InkWell(
            onTap: () => _pickAndUpdateTeamLogo(team, provider),
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(18), child: logo),
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.bg, width: 2),
                    ),
                    child: Icon(Icons.photo_camera_rounded, color: AppColors.textSecondary, size: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _formatDivisionLabel(ageGroup),
                style: TextStyle(color: AppColors.textMuted, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsMetrics(List<Player> players) {
    int totalMatches = 0;
    int totalWins = 0;
    int totalPoints = 0;
    
    for (var p in players) {
      totalMatches += p.matchesPlayed;
      totalWins += p.wins;
      totalPoints += p.points;
    }

    final winRate = totalMatches > 0 ? (totalWins / totalMatches * 100).toStringAsFixed(0) : '0';
    final avgPoints = totalMatches > 0 ? (totalPoints / totalMatches).toStringAsFixed(1) : '0.0';

    return StatStrip([
      ('$winRate%', 'Win rate'),
      (avgPoints, 'Points a game'),
      ('${players.length}', players.length == 1 ? 'Player' : 'Players'),
    ]);
  }

  Widget _buildActiveRoster(List<Player> players, String teamId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Players', action: 'Add player', onAction: () => _showAddPlayerDialog(context, teamId)),
        const SizedBox(height: 4),
        if (players.isEmpty)
          EmptyCard(
            icon: Icons.person_add_rounded,
            title: 'No players yet',
            message: 'Add your first player to start tracking stats and training.',
            action: 'Add player',
            onAction: () => _showAddPlayerDialog(context, teamId),
          )
        else
          for (final player in players) ...[_buildPlayerRow(player), const SizedBox(height: 10)],
      ],
    );
  }

  Widget _buildPlayerRow(Player player) {
    final winRate = player.matchesPlayed > 0 ? player.wins / player.matchesPlayed * 100 : 0.0;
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
                const SizedBox(height: 1),
                Text(
                  '${player.position}, ${player.matchesPlayed} games',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${player.points} pts',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Text(
                '${winRate.toStringAsFixed(0)}% wins',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommandStaff(
    String head,
    String asst,
    String? headPicUrl,
    String? asstPicUrl,
    String? teamId,
    String? currentCoachId,
    String? currentAsstId,
    Color teamColor,
    bool canAssignLeads,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Coaches'),
        const SizedBox(height: 4),
        SettingsGroup(
          children: [
            _staffRow(
              head,
              'Head coach',
              headPicUrl,
              canAssignLeads ? () => _showAssignStaffDialog(context, teamId, false, currentCoachId, currentAsstId) : null,
            ),
            _staffRow(
              asst,
              'Assistant coach',
              asstPicUrl,
              canAssignLeads ? () => _showAssignStaffDialog(context, teamId, true, currentCoachId, currentAsstId) : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _staffRow(String name, String role, String? imageUrl, VoidCallback? onAssign) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          if (name == 'Not assigned')
            const IconTile(Icons.person_add_rounded, size: 40)
          else
            UserAvatar(name: name, imageUrl: imageUrl, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name == 'Not assigned' ? name : name.displayCase,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Text(role, style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
          if (onAssign != null) TextButton(onPressed: onAssign, child: const Text('Assign')),
        ],
      ),
    );
  }

  Widget _buildBattleLog(Color teamColor, List<Battle> allBattles, List<Player> teamPlayers) {
    final teamPlayerIds = teamPlayers.map((p) => p.id).toSet();
    final teamBattles = allBattles.where((b) {
      return b.participantIds.any((pid) => teamPlayerIds.contains(pid));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Games'),
        const SizedBox(height: 4),
        if (teamBattles.isEmpty)
          const EmptyCard(
            icon: Icons.sports_basketball_rounded,
            title: 'No games yet',
            message: 'Games with players from this team show here.',
          )
        else
          for (final battle in teamBattles.take(3)) ...[_gameRow(battle), const SizedBox(height: 10)],
      ],
    );
  }

  Widget _gameRow(Battle battle) {
    final result = (battle.result ?? '').trim();
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const IconTile(Icons.sports_basketball_rounded),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              battle.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 10),
          StatusPill(
            result.isNotEmpty ? result : (battle.status == 'pending' ? 'Scheduled' : battle.status.displayCase),
            color: result.isNotEmpty ? null : AppColors.textMuted,
          ),
        ],
      ),
    );
  }

  void _showAssignStaffDialog(BuildContext context, String? teamId, bool isAssistant, String? currentCoachId, String? currentAsstId) {
    if (teamId == null) return;

    final provider = context.read<AcademyProvider>();
    if (provider.currentUser?.role != 'admin') {
      AppMessenger.showSnackBar(context, 
        const SnackBar(content: Text('Only the academy admin can assign coaches to teams.')),
      );
      return;
    }

    var allStaff = provider.getStaffListForAssignments();
    if (allStaff.isEmpty) {
      provider.loadAdminOverview();
      allStaff = provider.getStaffListForAssignments();
    }

    final eligible = allStaff.where((s) {
      return s.id != currentCoachId && s.id != currentAsstId;
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: _AcademyTheme.surfaceDim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isAssistant ? 'Choose assistant coach' : 'Choose head coach', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: _AcademyTheme.headlineFont)),
              const SizedBox(height: 16),
              Text('Coaches already on this team are not listed.', style: TextStyle(color: _AcademyTheme.outline, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0)),
              const SizedBox(height: 24),
              Flexible(
                child: eligible.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No other staff available to assign.', style: TextStyle(color: _AcademyTheme.outline)),
                        ),
                      )
                    : ListView.separated(
                  shrinkWrap: true,
                  itemCount: eligible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final staff = eligible[index];
                    return ListTile(
                      onTap: () async {
                        await provider.assignTeamLeadsInBackend(
                          teamId: teamId,
                          coachStaffId: isAssistant ? currentCoachId : staff.id,
                          assistantCoachStaffId: isAssistant ? staff.id : currentAsstId,
                          showSuccessMessage: false,
                        );
                        
                        if (context.mounted) {
                          Navigator.pop(context);
                          setState(() {});
                          AppMessenger.show(
                            context,
                            message: 'Team leads assigned successfully!',
                            kind: AppMessageKind.success,
                          );
                        }
                      },
                      leading: CircleAvatar(backgroundColor: _AcademyTheme.surfaceContainer, child: Icon(Icons.face, color: _AcademyTheme.primaryContainer, size: 20)),
                      title: Text(staff.name.displayCase, style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(staff.role.displayCase, style: TextStyle(color: _AcademyTheme.outline, fontSize: 12)),
                      trailing: Icon(Icons.add_circle_outline_rounded, color: _AcademyTheme.primaryContainer),
                      tileColor: _AcademyTheme.surfaceContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  void _showAddPlayerDialog(BuildContext context, String? teamId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => CreatePlayerDialog(
          teamId: teamId,
          onPlayerCreated: (playerData) {
            setState(() {});
          },
        ),
      ),
    );
  }
}

