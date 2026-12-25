import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:provider/provider.dart';
import 'package:ballchart/core/constants/relentless_program.dart';
import 'package:ballchart/core/models/development_models.dart';
import 'package:ballchart/core/repositories/development_repository.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:ballchart/features/player_development/view/my_development_screen.dart';
import 'package:ballchart/features/player_development/view/training_completion_report_screen.dart';
import '../../management/viewmodel/academy_provider.dart';

class PlayerStatsTab extends StatefulWidget {
  const PlayerStatsTab({super.key});

  @override
  PlayerStatsTabState createState() => PlayerStatsTabState();
}

class PlayerStatsTabState extends State<PlayerStatsTab> {
  static Color get primaryColor => AppColors.primary;
  static Color get surfaceContainer => AppColors.surface;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outlineColor => AppColors.textMuted;

  final DevelopmentRepository _devRepo = DevelopmentRepository();

  int _trainingDevPoints = 0;
  int _pendingTraining = 0;
  TrainingAssignmentDto? _lastCompletedTraining;
  bool _trainingLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataWithRetry();
    });
  }

  /// Called when switching back to the HOME tab so points stay up to date.
  Future<void> refreshTrainingSummary() async {
    await _loadTrainingSummary();
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    final academy = context.read<AcademyProvider>();
    for (var i = 0; i < retryCount; i++) {
      await academy.loadPlayerDashboard(force: i > 0);
      if (!mounted) return;
      final p = context.read<AcademyProvider>();
      if (p.playerDashboard != null) {
        await _loadTrainingSummary();
        return;
      }
      if (i < retryCount - 1) {
        await Future.delayed(Duration(seconds: 1 + i));
      }
    }
  }

  Future<void> _loadTrainingSummary() async {
    if (!mounted) return;
    setState(() => _trainingLoading = true);
    try {
      final points = await _devRepo.fetchMyPoints();
      final list = await _devRepo.fetchMyAssignments();
      if (!mounted) return;
      TrainingAssignmentDto? lastDone;
      for (final a in list) {
        if (a.status != 'completed') continue;
        if (lastDone == null) {
          lastDone = a;
          continue;
        }
        final ca = a.completedAt;
        final cb = lastDone.completedAt;
        if (ca != null && (cb == null || ca.isAfter(cb))) {
          lastDone = a;
        }
      }
      setState(() {
        _trainingDevPoints = points;
        _pendingTraining = list.where((a) => a.status == 'pending').length;
        _lastCompletedTraining = lastDone;
        _trainingLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _trainingLoading = false;
        });
      }
    }
  }

  Future<void> _openTraining() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MyDevelopmentScreen()),
    );
    if (mounted) await _loadTrainingSummary();
  }

  void _openReport(TrainingAssignmentDto a) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrainingCompletionReportScreen(assignment: a),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AcademyProvider>(
      builder: (context, provider, child) {
        if (provider.isPlayerLoading) {
          return SizedBox(
            height: 400,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  SizedBox(height: 16),
                  Text('Loading your dashboard…', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
          );
        }

        final err = provider.playerDashboardError;
        if (err != null) {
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
                            'Couldn\'t load dashboard',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            err,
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

        if (provider.playerDashboard == null) {
          return SizedBox(
            height: 400,
            child: Center(
              child: Text(
                'No dashboard data yet',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final dashboard = provider.playerDashboard!;
        final playerData = dashboard['player'] as Map<String, dynamic>? ?? {};
        final battleStats = _asStringMap(dashboard['battleStats']);

        return RefreshIndicator(
          color: primaryColor,
          onRefresh: () async {
            await provider.loadPlayerDashboard(force: true);
            await _loadTrainingSummary();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageTitle('Your season'),
                const SizedBox(height: 16),
                _buildPlayerStatsRow(playerData),
                const SizedBox(height: 12),
                _buildBattleSummary(battleStats),
                const SizedBox(height: 24),
                _buildTrainingAssignmentsCard(),
                const SizedBox(height: 20),
                const SectionHeader('Recent games'),
                const SizedBox(height: 4),
                _buildRecentGames(playerData, battleStats),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTrainingAssignmentsCard() {
    final last = _lastCompletedTraining;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(Icons.fitness_center_rounded),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Training',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              if (_trainingLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: primaryColor),
                )
              else
                StatusPill(
                  _pendingTraining == 0 ? 'All done' : '$_pendingTraining to do',
                  color: _pendingTraining == 0 ? AppColors.success : null,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$_trainingDevPoints',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              height: 1.1,
            ),
          ),
          Text(
            'points from completed training',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          if (last != null) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: AppColors.border),
            InkWell(
              onTap: () => _openReport(last),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            last.drillName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${last.focusArea}, +${last.pointsValue} points',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'View report',
                      style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(height: last == null ? 16 : 4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: _openTraining, child: const Text('Open my training')),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _asStringMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v));
    return {};
  }

  Widget _buildPlayerStatsRow(Map<String, dynamic> playerData) {
    final averages = _asStringMap(playerData['averages']);
    final stats = _asStringMap(playerData['stats']);
    String avg(String key) {
      final v = playerData[key] ?? averages[key] ?? stats[key] ?? 0;
      return v is num ? v.toStringAsFixed(1) : v.toString();
    }

    return StatStrip([
      (avg('ppg'), 'Points'),
      (avg('apg'), 'Assists'),
      (avg('rpg'), 'Rebounds'),
    ]);
  }

  Widget _buildBattleSummary(Map<String, dynamic> battleStats) {
    final mp = battleStats['matchesPlayed'] ?? battleStats['matches'] ?? battleStats['totalBattles'] ?? 0;
    final wins = battleStats['wins'] ?? 0;
    final pts = battleStats['points'] ?? battleStats['totalPoints'] ?? 0;
    return StatStrip([('$mp', 'Games'), ('$wins', 'Wins'), ('$pts', 'Total points')]);
  }

  Widget _buildRecentGames(Map<String, dynamic> playerData, Map<String, dynamic> battleStats) {
    final raw = battleStats['recentGames'] ?? playerData['recentGames'];
    final List<dynamic> games = raw is List ? raw : const [];

    if (games.isEmpty) {
      return const EmptyCard(
        icon: Icons.sports_basketball_rounded,
        title: 'No games played yet',
        message: 'Your results show here after your first recorded game.',
      );
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [for (final g in games.take(8)) _buildGameRow(_asStringMap(g))],
      ),
    );
  }

  Widget _buildGameRow(Map<String, dynamic> g) {
    final opponent = g['opponent']?.toString() ?? g['title']?.toString() ?? 'Game';
    final result = (g['result']?.toString() ?? g['outcome']?.toString() ?? '').toUpperCase();
    final line = g['statLine']?.toString() ?? g['summary']?.toString() ?? '';
    final won = result == 'W' || result == 'WIN';
    final lost = result == 'L' || result == 'LOSS';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (result.isNotEmpty)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: won
                    ? primaryColor.withOpacity(0.2)
                    : lost
                        ? AppColors.danger.withOpacity(0.2)
                        : surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  result.length > 3 ? result.substring(0, 1) : result,
                  style: TextStyle(
                    color: won ? primaryColor : (lost ? AppColors.danger : outlineColor),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          if (result.isNotEmpty) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(opponent, style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                if (line.isNotEmpty)
                  Text(line, style: TextStyle(color: outlineColor, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
