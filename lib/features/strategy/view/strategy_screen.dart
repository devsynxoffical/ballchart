import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/basketball_strategy.dart';
import '../../../core/models/strategy_model.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/video_thumbnail.dart';
import '../../../core/widgets/dialogues/CreateStrategyDialog.dart';
import '../../../core/widgets/dialogues/strategy_creation_options_sheet.dart';
import 'package:ballchart/core/repositories/development_repository.dart';

import '../../management/viewmodel/academy_provider.dart';
import '../../player_development/view/my_development_screen.dart';
import '../../profile/viewmodel/profile_viewmodel.dart';
import '../viewmodel/strategy_viewmodel.dart';
import 'strategy_detail_screen.dart';

class StrategyScreen extends StatefulWidget {
  const StrategyScreen({super.key});

  @override
  State<StrategyScreen> createState() => _StrategyScreenState();
}

enum _StrategyMediaFilter { all, video, nonVideo }

class _StrategyScreenState extends State<StrategyScreen> {
  _StrategyMediaFilter _mediaFilter = _StrategyMediaFilter.all;
  StrategyViewmodel? _strategyViewmodel;
  int? _formationKpi;
  int? _drillKpi;

  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataWithRetry();
    });
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        final vm = context.read<StrategyViewmodel>();
        _strategyViewmodel = vm;
        await vm.loadStrategies();
        if (vm.errorMessage != null && vm.allStrategies.isEmpty) {
          throw Exception(vm.errorMessage);
        }
        vm.startLiveSync(); // Start real-time updates
        
        final profileVm = context.read<ProfileViewmodel>();
        if (profileVm.user == null) {
          await profileVm.loadProfile(forceRefresh: true);
        }
        final isPlayer = (profileVm.user?.role ?? '').toLowerCase() == 'player';
        if (isPlayer) {
          await context.read<AcademyProvider>().loadPlayerDashboard(force: true);
        }
        await _loadStrategyKpis();
        break; // Success, exit retry loop
      } catch (e) {
        if (i == retryCount - 1) {
          // Last retry failed, show error
          if (mounted) {
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load strategies: ${e.toString().replaceAll('Exception: ', '')}'),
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

  Future<void> _loadStrategyKpis() async {
    try {
      final cat = await DevelopmentRepository().fetchCatalog();
      if (!mounted) return;
      setState(() {
        _formationKpi = cat.formationEngagementPct;
        _drillKpi = cat.drillCompletionPct;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _formationKpi = null;
          _drillKpi = null;
        });
      }
    }
  }

  String _pctLabel(int? v) => v == null ? '—' : '$v%';

  bool get _isPlayerUser =>
      (context.read<ProfileViewmodel>().user?.role ?? '').toLowerCase() == 'player';

  @override
  void dispose() {
    _strategyViewmodel?.stopLiveSync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 24),
          child: Consumer<StrategyViewmodel>(
            builder: (context, vm, _) {
              // Show loading state
              if (vm.isLoading && vm.allStrategies.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: primaryColor),
                      SizedBox(height: 16),
                      Text('Loading Strategies...', style: TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                );
              }

              // Show error state
              if (vm.errorMessage != null && vm.allStrategies.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, color: AppColors.danger, size: 64),
                        const SizedBox(height: 16),
                        Text(
                          'Error Loading Strategies',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          vm.errorMessage!,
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
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 14),
                  if (_formationKpi != null || _drillKpi != null) ...[
                    _buildFormationAnalytics(),
                    const SizedBox(height: 20),
                  ],
                  _buildMediaFilterRow(),
                  const SizedBox(height: 14),
                  ..._buildPlaybookItems(vm),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Consumer<AcademyProvider>(
      builder: (context, academy, _) {
        final canCreate = academy.hasPermission('createStrategy');
        final isPlayer = (context.watch<ProfileViewmodel>().user?.role ?? '').toLowerCase() == 'player';

        return Row(
          children: [
            const Expanded(child: PageTitle('Playbook')),
            if (isPlayer)
              IconButton(
                tooltip: 'My training',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MyDevelopmentScreen()),
                  );
                },
                icon: Icon(Icons.fitness_center_rounded, color: primaryColor, size: 26),
              ),
            if (canCreate && !isPlayer)
              GestureDetector(
                onTap: () => _openStrategyCreationFlow(context),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                  child: Icon(Icons.add, color: AppColors.onPrimary, size: 24),
                ),
              ),
          ],
        );
      },
    );
  }

  bool _strategyHasVideo(StrategyModel s) => s.videoUrl.trim().isNotEmpty;

  List<StrategyModel> _visibleStrategies(StrategyViewmodel vm) {
    var list = vm.strategies;
    final profileVm = context.read<ProfileViewmodel>();
    final isPlayer = (profileVm.user?.role ?? '').toLowerCase() == 'player';

    if (isPlayer) {
      final playerId = (profileVm.user?.id ?? '').trim();
      final academy = context.read<AcademyProvider>();
      final teamIds = <String>{};

      final dashboardTeams = academy.playerDashboard?['teams'];
      if (dashboardTeams is List) {
        for (final t in dashboardTeams) {
          if (t is! Map) continue;
          final id = (t['_id'] ?? t['id'] ?? '').toString().trim();
          if (id.isNotEmpty) teamIds.add(id);
        }
      }

      final playerData = academy.playerDashboard?['player'];
      if (playerData is Map) {
        final directTeamId = (playerData['teamId'] ?? playerData['team']?['_id'] ?? '').toString().trim();
        if (directTeamId.isNotEmpty) teamIds.add(directTeamId);
      }

      for (final team in academy.academy.teams) {
        final hasPlayer = team.players.any((p) => p.id == playerId || p.email == profileVm.user?.email);
        if (hasPlayer && team.id.trim().isNotEmpty) {
          teamIds.add(team.id.trim());
        }
      }

      list = list.where((s) {
        final meta = s.metadata ?? const <String, dynamic>{};
        final assignedPlayerId = (meta['assignedPlayerId'] ?? '').toString().trim();
        final assignedTeamId = (meta['assignedTeamId'] ?? '').toString().trim();

        // Global strategy (not assigned to specific player/team).
        if (assignedPlayerId.isEmpty && assignedTeamId.isEmpty) return true;
        // Player assignment has priority.
        if (assignedPlayerId.isNotEmpty) return assignedPlayerId == playerId;
        // Team assignment fallback.
        return assignedTeamId.isNotEmpty && teamIds.contains(assignedTeamId);
      }).toList();
    }

    switch (_mediaFilter) {
      case _StrategyMediaFilter.all:
        return list;
      case _StrategyMediaFilter.video:
        return list.where(_strategyHasVideo).toList();
      case _StrategyMediaFilter.nonVideo:
        return list.where((s) => !_strategyHasVideo(s)).toList();
    }
  }

  Widget _buildMediaFilterRow() {
    Widget chip(String label, _StrategyMediaFilter value) {
      final selected = _mediaFilter == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => setState(() => _mediaFilter = value),
          backgroundColor: AppColors.surface,
          selectedColor: AppColors.primary,
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
          shape: const StadiumBorder(),
          labelStyle: TextStyle(
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('All', _StrategyMediaFilter.all),
        chip('With video', _StrategyMediaFilter.video),
        chip('No video', _StrategyMediaFilter.nonVideo),
      ],
    );
  }

  Widget _buildFormationAnalytics() {
    return StatStrip([
      (_pctLabel(_formationKpi), 'Set recognition'),
      (_pctLabel(_drillKpi), 'Drills completed'),
    ]);
  }

  List<Widget> _buildPlaybookItems(StrategyViewmodel vm) {
    final items = _visibleStrategies(vm);
    if (items.isEmpty) {
      return [
        if (vm.allStrategies.isEmpty)
          const EmptyCard(
            icon: Icons.menu_book_rounded,
            title: 'No plays yet',
            message: 'Plays your coaches share with you appear here.',
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No plays match this filter.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
      ];
    }
    return [
      for (final s in items) ...[_playbookItem(s), const SizedBox(height: 10)],
    ];
  }

  Widget _playbookItem(StrategyModel s) {
    final hasVideo = _strategyHasVideo(s);
    final thumb = resolveStrategyThumbnailDisplay(s).trim();
    final meta = s.metadata ?? const <String, dynamic>{};
    final assigned = _isPlayerUser &&
        ((meta['assignedTeamId'] ?? '').toString().trim().isNotEmpty ||
            (meta['assignedPlayerId'] ?? '').toString().trim().isNotEmpty);
    final icon = Icon(
      hasVideo ? Icons.play_circle_outline_rounded : Icons.sports_basketball_outlined,
      color: hasVideo ? AppColors.primary : AppColors.textHint,
      size: 26,
    );

    return AppCard(
      onTap: () => _openStrategyDetailsPage(s),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 76,
              height: 60,
              color: AppColors.surfaceAlt,
              child: thumb.isEmpty
                  ? icon
                  : Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => icon),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  [BasketballStrategy.categoryLabel(s.category), if (hasVideo) 'video'].join(', '),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                if (assigned)
                  Text(
                    'Assigned to you',
                    style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }

  void _openStrategyDetailsPage(StrategyModel s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StrategyDetailScreen(strategy: s),
      ),
    );
  }

  Future<void> _openStrategyCreationFlow(BuildContext context) async {
    final vm = context.read<StrategyViewmodel>();
    final entry = await showStrategyCreationOptionsSheet(context);
    if (!context.mounted || entry == null) return;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => CreateStrategyDialog(
        entry: entry,
        onStrategyCreated:
            (title, description, category, sourceTypeForApi, plays, imagePath, videoUrl, tags, referenceUrl) async {
          await vm.createStrategy(
                title: title,
                category: category,
                sourceType: sourceTypeForApi,
                sourceText: description,
                videoUrl: (videoUrl ?? '').trim().isEmpty ? null : videoUrl!.trim(),
                tags: tags,
                metadata: {
                  'playSteps': plays,
                  'revisionState': 'draft',
                  'creationEntry': entry.name,
                  if (referenceUrl != null && referenceUrl.trim().isNotEmpty) 'referenceUrl': referenceUrl.trim(),
                  if (imagePath != null && imagePath.isNotEmpty) 'localDiagramPath': imagePath,
                },
              );
        },
      ),
    );

    if (created == true && mounted) {
      AppMessenger.show(
        context,
        message: 'Strategy created successfully!',
        kind: AppMessageKind.success,
      );
    }
  }

}



