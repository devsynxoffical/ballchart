import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:ballchart/core/widgets/user_avatar.dart';
import 'package:provider/provider.dart';

import 'package:ballchart/core/models/battle_model.dart';
import 'package:ballchart/features/battle/viewmodel/battle_viewmodel.dart';
import 'package:ballchart/features/profile/viewmodel/profile_viewmodel.dart';
import 'package:ballchart/features/tactics/view/tactical_lab_screen.dart';

/// Game hub + play-by-play for one scheduled game (join, roster, tactical lab).
Future<void> showBattleHubBottomSheet(
  BuildContext context, {
  required BattleModel battle,
  required BattleViewmodel battleVm,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SizedBox(
      height: MediaQuery.of(ctx).size.height * 0.88,
      child: DefaultTabController(
        length: 2,
        child: _BattleHubContent(
          battle: battle,
          battleVm: battleVm,
        ),
      ),
    ),
  );
}

class _BattleHubContent extends StatelessWidget {
  const _BattleHubContent({
    required this.battle,
    required this.battleVm,
  });

  final BattleModel battle;
  final BattleViewmodel battleVm;

  static Color get primaryColor => AppColors.primary;
  static Color get outlineColor => AppColors.textMuted;

  String _when(DateTime d) => formatGameTime(d);

  /// Runs a game action, then reports how it went and closes the sheet.
  Future<void> _run(BuildContext context, Future<void> Function() action, String success) async {
    await action();
    if (!context.mounted) return;
    final err = battleVm.errorMessage;
    if (err != null) {
      AppMessenger.show(context, message: err, kind: AppMessageKind.error);
      return;
    }
    Navigator.pop(context);
    AppMessenger.show(context, message: success, kind: AppMessageKind.success);
  }

  Future<void> _finish(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => const _FinishGameDialog(),
    );
    if (result == null || !context.mounted) return;
    await _run(
      context,
      () => battleVm.finishBattle(battle.id, result: result.isEmpty ? null : result),
      'Game finished',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<ProfileViewmodel>().user;
    final isHost = (user?.id ?? '') == battle.hostId;
    final canJoin = battle.canJoin && !battle.isFull && battle.isPending;

    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(color: outlineColor.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4)),
        ),
        TabBar(
          labelColor: primaryColor,
          unselectedLabelColor: outlineColor,
          indicatorColor: primaryColor,
          tabs: const [
            Tab(text: 'Details'),
            Tab(text: 'Timeline'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _commandTab(context, isHost, canJoin),
              _playByPlayTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _commandTab(BuildContext context, bool isHost, bool canJoin) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        Text(
          battle.displayTitle,
          style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          _when(battle.dateTime),
          style: TextStyle(color: outlineColor.withValues(alpha: 0.95), fontSize: 12),
        ),
        if (battle.location.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.place_outlined, size: 14, color: outlineColor.withValues(alpha: 0.9)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  battle.location.trim(),
                  style: TextStyle(color: outlineColor.withValues(alpha: 0.95), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              label: Text(battle.statusDisplayLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              backgroundColor: primaryColor.withValues(alpha: 0.15),
              side: BorderSide(color: primaryColor.withValues(alpha: 0.4)),
            ),
            Chip(
              label: Text('${battle.participantCount}/${battle.maxParticipants} rostered', style: const TextStyle(fontSize: 11)),
              backgroundColor: AppColors.fg(0.10),
            ),
            if (battle.isJoined)
              Chip(
                label: Text('You are in', style: TextStyle(fontSize: 11, color: AppColors.success)),
                backgroundColor: AppColors.success.withValues(alpha: 0.13),
              ),
          ],
        ),
        if (battle.description != null && battle.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(battle.description!, style: TextStyle(color: outlineColor.withValues(alpha: 0.95), fontSize: 13, height: 1.4)),
        ],
        const SizedBox(height: 20),
        Text('Roster', style: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0)),
        const SizedBox(height: 8),
        ...battle.participants.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                UserAvatar(
                  name: p.name,
                  imageUrl: p.avatarUrl,
                  size: 36,
                  usePersonIconFallback: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                      Text(p.role.displayCase, style: TextStyle(color: outlineColor.withValues(alpha: 0.8), fontSize: 11)),
                    ],
                  ),
                ),
                if (p.id == battle.hostId)
                  Text('Host', style: TextStyle(color: primaryColor.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        if (battle.participants.isEmpty)
          Text('No participants yet.', style: TextStyle(color: outlineColor.withValues(alpha: 0.8))),
        const SizedBox(height: 24),
        if (canJoin && !battle.isJoined)
          ElevatedButton.icon(
            onPressed: () => _run(context, () => battleVm.joinBattle(battle.id), 'You joined the game'),
            icon: const Icon(Icons.how_to_reg_rounded, size: 20),
            label: const Text('Join this game'),
          ),
        if (battle.isJoined && battle.isPending && !isHost)
          OutlinedButton.icon(
            onPressed: () => _run(context, () => battleVm.leaveBattle(battle.id), 'You left the game'),
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text('Leave game'),
          ),
        if (isHost && battle.isPending) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _run(context, () => battleVm.startBattle(battle.id), 'Game started'),
            icon: const Icon(Icons.play_arrow_rounded, size: 22),
            label: const Text('Start game'),
          ),
        ],
        if (isHost && (battle.isOngoing || battle.isPausedSession)) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _finish(context),
            icon: const Icon(Icons.flag_rounded, size: 20),
            label: const Text('Finish game'),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            side: BorderSide(color: outlineColor.withValues(alpha: 0.4)),
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TacticalLabScreen(battleId: battle.id),
              ),
            );
          },
          icon: const Icon(Icons.grid_4x4_outlined),
          label: const Text('Open tactical lab'),
        ),
      ],
    );
  }

  Widget _playByPlayTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: [
        _event('Scheduled', battle.statusDisplayLabel, _when(battle.dateTime)),
        if (battle.isOngoing || battle.isPausedSession)
          _event('Session', battle.isPausedSession ? 'Paused' : 'In progress', ''),
        if (battle.isFinished && battle.result != null && battle.result!.isNotEmpty)
          _event('Result', battle.result!, 'Final'),
      ],
    );
  }

  Widget _event(String title, String body, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: primaryColor, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(body, style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                const SizedBox(height: 2),
                Text(time, style: TextStyle(color: outlineColor.withValues(alpha: 0.8), fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishGameDialog extends StatefulWidget {
  const _FinishGameDialog();

  @override
  State<_FinishGameDialog> createState() => _FinishGameDialogState();
}

class _FinishGameDialogState extends State<_FinishGameDialog> {
  final _result = TextEditingController();

  @override
  void dispose() {
    _result.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Finish game'),
      content: TextField(
        controller: _result,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Final score (optional)', hintText: '78 : 72'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, _result.text.trim()),
          child: const Text('Finish'),
        ),
      ],
    );
  }
}
