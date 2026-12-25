import 'package:flutter/material.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:ballchart/core/widgets/dialogues/CreateTeamDialog.dart';
import 'package:ballchart/features/coach/team_details/view/team_detail_screen.dart';
import 'package:ballchart/features/player_development/view/coach_training_assignment_screen.dart';
import 'package:ballchart/core/models/battle_model.dart';
import 'package:ballchart/core/models/local_academy_models.dart';
import 'package:ballchart/core/services/api_service.dart';
import '../../../../management/viewmodel/academy_provider.dart';
import 'package:provider/provider.dart';

class TeamsTab extends StatefulWidget {
  const TeamsTab({super.key});

  @override
  State<TeamsTab> createState() => _TeamsTabState();
}

class _TeamsTabState extends State<TeamsTab> {
  // BallChart Redesign Tokens - Same as Admin Panel
  static Color get primaryColor => AppColors.primary;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outlineColor => AppColors.textMuted;

  @override
  void initState() {
    super.initState();
    // Load data when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataWithRetry();
    });
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        await context.read<AcademyProvider>().loadCoachDashboard(force: true);
        break; // Success, exit retry loop
      } catch (e) {
        if (i == retryCount - 1) {
          // Last retry failed, show error
          if (mounted) {
            String errorMessage = e.toString();
            
            // Handle specific error cases
            if (errorMessage.contains('401') || errorMessage.contains('Unauthorized')) {
              errorMessage = 'Authentication failed. Please log in again.';
            } else if (errorMessage.contains('403') || errorMessage.contains('Forbidden')) {
              errorMessage = 'Access denied. You do not have permission to view coach data.';
            } else if (errorMessage.contains('Cannot read properties of undefined')) {
              errorMessage = 'Connection error. Please check your internet connection.';
            } else if (errorMessage.contains('Network')) {
              errorMessage = 'Network error. Please check your connection and try again.';
            } else if (errorMessage.contains('timeout')) {
              errorMessage = 'Request timeout. Please try again.';
            } else {
              errorMessage = errorMessage.replaceAll('Exception: ', '');
            }
            
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load coach data: $errorMessage'),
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
    return Consumer<AcademyProvider>(
      builder: (context, provider, child) {
        // Show loading state
        if (provider.isCoachLoading) {
          return SizedBox(
            height: 400,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  SizedBox(height: 16),
                  Text('Loading Coach Dashboard...', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
          );
        }

        // Only block on errors when coach dashboard did not load (avoid stale global errors from admin/other flows).
        if (provider.error != null && provider.coachDashboard == null && !provider.isCoachLoading) {
          return SizedBox(
            height: 400,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: outlineColor.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.error_outline, color: AppColors.danger, size: 48),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Error Loading Data',
                            style: TextStyle(
                              color: AppColors.textPrimary, 
                              fontSize: 20, 
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            provider.error!,
                            style: TextStyle(color: outlineColor, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: () => _loadDataWithRetry(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: AppColors.onPrimary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Retry',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700, 
                                  letterSpacing: 0,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Show empty state with retry (dashboard cleared by a race, or never loaded)
        if (provider.coachDashboard == null) {
          return SizedBox(
            height: 400,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'No coach data available',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Pull to refresh or tap retry to load your teams.',
                      style: TextStyle(color: outlineColor, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => _loadDataWithRetry(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text(
                          'Retry',
                          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final dashboard = provider.coachDashboard!;
        final allTeams = (dashboard['teams'] as List? ?? [])
            .map((e) => e is Map ? Map<String, dynamic>.from(e as Map) : <String, dynamic>{})
            .where((m) => m.isNotEmpty)
            .toList();

        final teams = allTeams;

        return RefreshIndicator(
          color: primaryColor,
          backgroundColor: surfaceHigh,
          onRefresh: () => _loadDataWithRetry(),
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageTitle(
                'My teams',
                subtitle: teams.isEmpty
                    ? 'No teams assigned yet'
                    : '${teams.length} ${teams.length == 1 ? 'team' : 'teams'}, '
                        '${_totalPlayersAcross(teams)} ${_totalPlayersAcross(teams) == 1 ? 'player' : 'players'}',
              ),
              const SizedBox(height: 18),
              if (teams.isEmpty)
                const EmptyCard(
                  icon: Icons.groups_rounded,
                  title: 'No teams assigned',
                  message: 'Ask your academy admin to add you to a team. It will show up here.',
                )
              else
                for (final team in teams) ...[
                  _buildSquadCard(team, provider),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 12),
              _buildAssignTrainingEntry(),
              const SizedBox(height: 20),
              const SectionHeader('Next game'),
              const SizedBox(height: 4),
              _buildNextBattleCard(dashboard),
              const SizedBox(height: 20),
              const SectionHeader('Top scorer'),
              const SizedBox(height: 4),
              _buildTopScorer(teams),
              const SizedBox(height: 24),
            ],
          ),
        ),
        );
      },
    );
  }

  Widget _buildAssignTrainingEntry() {
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => const CoachTrainingAssignmentScreen(),
        ),
      ),
      child: Row(
        children: [
          const IconTile(Icons.fitness_center_rounded),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assign training',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Set a drill for a player. They earn points when it is done.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }

  String? _staffRefId(dynamic v) {
    if (v == null) return null;
    if (v is Map) return v['_id']?.toString();
    return v.toString();
  }

  Map<String, int> _aggregatePlayerStats(Map<String, dynamic> team) {
    int matches = 0, wins = 0;
    for (final p in (team['players'] as List?) ?? []) {
      if (p is! Map) continue;
      final stats = p['stats'];
      if (stats is Map) {
        matches += ((stats['matchesPlayed'] as num?) ?? 0).toInt();
        wins += ((stats['wins'] as num?) ?? 0).toInt();
      }
    }
    return {'matches': matches, 'wins': wins};
  }

  String _teamWinRateLabel(Map<String, dynamic> team) {
    final s = _aggregatePlayerStats(team);
    final m = s['matches'] ?? 0;
    final w = s['wins'] ?? 0;
    if (m <= 0) return '—';
    return '${((w / m) * 100).round()}%';
  }

  int _totalPlayersAcross(List<Map<String, dynamic>> teams) {
    var n = 0;
    for (final t in teams) {
      n += ((t['players'] as List?)?.length ?? 0);
    }
    return n;
  }

  Map<String, dynamic>? _topPerformerFromTeams(List<Map<String, dynamic>> teams) {
    Map<String, dynamic>? best;
    var bestPts = -1;
    for (final t in teams) {
      for (final p in (t['players'] as List?) ?? []) {
        if (p is! Map) continue;
        final stats = p['stats'];
        final pts = stats is Map ? ((stats['points'] as num?) ?? 0).toInt() : 0;
        if (pts > bestPts) {
          bestPts = pts;
          best = Map<String, dynamic>.from(p.map((k, v) => MapEntry(k.toString(), v)));
          best['_squadName'] = t['name']?.toString() ?? '';
        }
      }
    }
    if (best == null || bestPts < 0) return null;
    return best;
  }

  Widget _buildSquadCard(Map<String, dynamic> team, AcademyProvider provider) {
    final cv = team['colorValue'];
    final color = cv is int ? Color(cv) : AppColors.primary;
    final userId = provider.currentUser?.id;
    final coachId = _staffRefId(team['coachStaffId']);
    final assistantId = _staffRefId(team['assistantCoachStaffId']);
    final role = userId != null && coachId == userId
        ? 'Head coach'
        : userId != null && assistantId == userId
            ? 'Assistant coach'
            : 'Staff';
    final name = (team['name']?.toString() ?? '').trim();
    final displayName = name.isEmpty ? 'Unnamed team' : name;
    final age = (team['ageGroup']?.toString() ?? '').trim();
    final division = age.isEmpty || age.toLowerCase() == 'open' ? 'Open division' : '${age.toUpperCase()} division';
    final players = (team['players'] as List?)?.length ?? 0;

    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeamDetailScreen(
            teamId: team['_id']?.toString(),
            teamName: name,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
                child: Text(
                  displayName[0].toUpperCase(),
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
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(division, style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(role),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              _metric('$players', players == 1 ? 'player' : 'players'),
              const SizedBox(width: 24),
              _metric(_teamWinRateLabel(team), 'win rate'),
              const Spacer(),
              Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(String value, String label) {
    return Text.rich(
      TextSpan(
        text: value,
        style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
        children: [
          TextSpan(
            text: ' $label',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }

  Widget _buildNextBattleCard(Map<String, dynamic> dashboard) {
    final battles = (dashboard['upcomingBattles'] as List? ?? []).whereType<Map>();
    if (battles.isEmpty) {
      return const EmptyCard(
        icon: Icons.event_rounded,
        title: 'No games scheduled',
        message: 'Upcoming games from your academy appear here.',
      );
    }
    final next = Map<String, dynamic>.from(battles.first);
    final when = DateTime.tryParse(next['dateTime']?.toString() ?? '');
    final location = (next['location']?.toString() ?? '').trim();
    final title = BattleModel.titleFromMap(next);
    return AppCard(
      child: Row(
        children: [
          const IconTile(Icons.sports_basketball_rounded),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (when != null) formatGameTime(when),
                    if (location.isNotEmpty && location != title) location,
                  ].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopScorer(List<Map<String, dynamic>> teams) {
    final top = _topPerformerFromTeams(teams);
    final stats = top?['stats'];
    final points = stats is Map ? ((stats['points'] as num?) ?? 0).toInt() : 0;
    if (top == null || points <= 0) {
      return const EmptyCard(
        icon: Icons.emoji_events_rounded,
        title: 'No scores yet',
        message: 'Your leading scorer shows here once games are recorded.',
      );
    }
    final name = (top['username'] ?? top['name'] ?? 'Player').toString();
    final position = (top['position'] ?? '').toString().trim();
    final squad = (top['_squadName'] ?? '').toString().trim();
    final image = ApiService.resolveMediaUrl(
      top['profileImageUrl']?.toString() ?? top['profilePic']?.toString(),
    );
    return AppCard(
      child: Row(
        children: [
          UserAvatar(name: name, imageUrl: image.isEmpty ? null : image, size: 46),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.displayCase,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  [position, squad].where((e) => e.isNotEmpty).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          _metric('$points', 'pts'),
        ],
      ),
    );
  }
}
