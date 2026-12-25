import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';
import '../viewmodel/battle_viewmodel.dart';
import '../../../core/models/battle_model.dart';
import '../../../core/models/tactical/tactical_schema.dart';
import '../../../core/widgets/dialogues/create_battle_sheet.dart';
import '../../management/viewmodel/academy_provider.dart';
import '../../profile/viewmodel/profile_viewmodel.dart';
import '../../tactics/view/tactical_lab_screen.dart';
import '../widgets/battle_hub_sheet.dart';

enum _BattleListFilter { all, scheduled, live, paused, finished }

class BattleScreen extends StatefulWidget {
  const BattleScreen({super.key});

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  BattleViewmodel? _battleViewmodel;
  _BattleListFilter _battleFilter = _BattleListFilter.all;
  
  static Color get primaryColor => AppColors.primary; // FDB927 equivalent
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
        final battleViewModel = context.read<BattleViewmodel>();
        _battleViewmodel = battleViewModel;
        await battleViewModel.loadBattles();
        battleViewModel.startLiveUpdates(); // Start real-time updates
        
        final profileViewModel = context.read<ProfileViewmodel>();
        if (profileViewModel.user == null) {
          await profileViewModel.loadProfile(forceRefresh: true);
        }
        break; // Success, exit retry loop
      } catch (e) {
        if (i == retryCount - 1) {
          // Last retry failed, show error
          if (mounted) {
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load games: ${e.toString().replaceAll('Exception: ', '')}'),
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
  void dispose() {
    _battleViewmodel?.stopLiveUpdates();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final battleVm = context.watch<BattleViewmodel>();
    final academyVm = context.watch<AcademyProvider>();

    // Show loading state
    if (battleVm.isLoading && battleVm.battles.isEmpty) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: primaryColor),
              SizedBox(height: 16),
              Text('Loading games...', style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    // Show error state
    if (battleVm.errorMessage != null && battleVm.battles.isEmpty) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: AppColors.danger, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Error Loading Games',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  battleVm.errorMessage!,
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
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      floatingActionButton: academyVm.hasPermission('createBattle')
          ? FloatingActionButton(
              heroTag: 'battle_fab',
              backgroundColor: primaryColor,
              onPressed: () => showCreateBattleSheet(
                    context,
                    ),
              child: Icon(Icons.add, color: AppColors.onPrimary),
            )
          : null,
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: bgColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageTitle(
                'Games',
                trailing: IconButton(
                  tooltip: 'Tactical lab',
                  onPressed: () {
                    final id = _featuredBattle(battleVm.battles)?.id;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TacticalLabScreen(battleId: id),
                      ),
                    );
                  },
                  icon: Icon(Icons.draw_outlined, color: AppColors.primary, size: 26),
                ),
              ),
              const SizedBox(height: 16),
              _buildLiveBattleHero(battleVm, onOpenHub: (b) => _openBattleHub(battleVm, b)),
              const SizedBox(height: 24),
              _buildBattleRepository(battleVm),
            ],
          ),
        ),
      ),
    );
  }

  BattleModel? _featuredBattle(List<BattleModel> battles) {
    BattleModel? live;
    for (final b in battles) {
      if (b.isOngoing && !b.isPausedSession) {
        live = b;
        break;
      }
    }
    if (live != null) return live;
    final pending = battles.where((b) => b.isPending).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return pending.isNotEmpty ? pending.first : (battles.isNotEmpty ? battles.first : null);
  }

  void _openBattleHub(BattleViewmodel vm, BattleModel b) {
    showBattleHubBottomSheet(context, battle: b, battleVm: vm);
  }

  List<BattleModel> _filteredBattles(BattleViewmodel vm) {
    final list = vm.battles;
    switch (_battleFilter) {
      case _BattleListFilter.all:
        return list;
      case _BattleListFilter.scheduled:
        return list.where((b) => b.sessionPhase == BattleSessionPhase.scheduled).toList();
      case _BattleListFilter.live:
        return list.where((b) => b.sessionPhase == BattleSessionPhase.live).toList();
      case _BattleListFilter.paused:
        return list.where((b) => b.isPausedSession).toList();
      case _BattleListFilter.finished:
        return list.where((b) => b.sessionPhase == BattleSessionPhase.finished).toList();
    }
  }

  Widget _buildLiveBattleHero(BattleViewmodel vm, {required void Function(BattleModel) onOpenHub}) {
    final featured = _featuredBattle(vm.battles);
    if (featured == null) {
      return const EmptyCard(
        icon: Icons.sports_basketball_rounded,
        title: 'No games yet',
        message: 'Scheduled games appear here with their time, place and result.',
      );
    }

    final isLive = featured.sessionPhase == BattleSessionPhase.live;
    final host = featured.hostName.isNotEmpty ? featured.hostName.displayCase : 'Host';
    final opponent = featured.participants.isNotEmpty
        ? featured.participants.first.name.displayCase
        : (featured.maxParticipants > 1 ? 'Opponent to be decided' : 'Open');
    final result = (featured.result ?? '').trim();
    final location = featured.location.trim();
    final description = (featured.description ?? '').trim();

    return AppCard(
      padding: const EdgeInsets.all(20),
      onTap: () => onOpenHub(featured),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                isLive
                    ? 'Live now'
                    : featured.isPending
                        ? 'Next game'
                        : featured.statusDisplayLabel,
                color: _accentForBattle(featured),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            featured.displayTitle,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text('$host vs $opponent', style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
          const SizedBox(height: 16),
          _heroDetail(Icons.schedule_rounded, formatGameTime(featured.dateTime)),
          if (location.isNotEmpty) _heroDetail(Icons.place_outlined, location),
          if (featured.isFinished && result.isNotEmpty)
            _heroDetail(Icons.emoji_events_outlined, result),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onOpenHub(featured),
              child: const Text('Open game'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroDetail(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleFilterRow() {
    Widget chip(String label, _BattleListFilter value) {
      final selected = _battleFilter == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => setState(() => _battleFilter = value),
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

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          chip('All', _BattleListFilter.all),
          chip('Scheduled', _BattleListFilter.scheduled),
          chip('Live', _BattleListFilter.live),
          chip('Paused', _BattleListFilter.paused),
          chip('Finished', _BattleListFilter.finished),
        ],
      ),
    );
  }

  Color _accentForBattle(BattleModel b) {
    if (b.isPausedSession) return AppColors.warning;
    if (b.isOngoing) return AppColors.danger;
    if (b.isPending) return AppColors.primary;
    return AppColors.textMuted;
  }

  Widget _buildBattleRepository(BattleViewmodel vm) {
    final rows = _filteredBattles(vm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Schedule'),
        const SizedBox(height: 4),
        _buildBattleFilterRow(),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              vm.battles.isEmpty ? 'No games scheduled.' : 'No games match this filter.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          )
        else
          for (final b in rows) ...[
            _battleDataRow(b, vm),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _battleDataRow(BattleModel b, BattleViewmodel vm) {
    final location = b.location.trim();
    final result = (b.result ?? '').trim();
    final date = b.dateTime.toLocal();
    final parts = formatGameTime(b.dateTime).split(' ');
    final canEdit = b.isPending && context.read<AcademyProvider>().hasPermission('createBattle');

    return GestureDetector(
      onLongPress: canEdit ? () => showCreateBattleSheet(context, existing: b) : null,
      child: AppCard(
        onTap: () => _openBattleHub(vm, b),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    parts[2].replaceAll(',', ''),
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.15),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${parts.last}, ${location.isEmpty ? 'location to be decided' : location}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  if (b.isFinished && result.isNotEmpty)
                    Text(
                      result,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (canEdit)
              IconButton(
                tooltip: 'Edit game',
                onPressed: () => showCreateBattleSheet(context, existing: b),
                icon: Icon(Icons.edit_outlined, color: AppColors.textMuted, size: 20),
              )
            else
              StatusPill(b.statusDisplayLabel, color: _accentForBattle(b)),
          ],
        ),
      ),
    );
  }
}
