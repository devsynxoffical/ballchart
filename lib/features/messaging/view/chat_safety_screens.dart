import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/models/messaging_models.dart';
import 'package:ballchart/core/repositories/messaging_repository.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:ballchart/features/messaging/widgets/chat_safety.dart';
import 'package:ballchart/features/messaging/widgets/messaging_avatar.dart';

/// Messages that members of the academy reported. Academy admins only.
class ReportedMessagesScreen extends StatelessWidget {
  const ReportedMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = MessagingRepository();
    return _SafetyList<MessageReport>(
      title: 'Reported messages',
      load: repo.fetchReports,
      emptyIcon: Icons.verified_user_outlined,
      emptyTitle: 'Nothing to review',
      emptyMessage: 'Messages that members report show up here.',
      itemBuilder: (context, report, act) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kReportReasons[report.reason] ?? 'Reported',
              style: TextStyle(color: AppColors.danger, fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              report.body.isEmpty ? 'No message text' : report.body,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 16, height: 1.4),
            ),
            const SizedBox(height: 8),
            Text(
              'Sent by ${report.reportedName.isEmpty ? 'a deleted account' : report.reportedName}\n'
              'Reported by ${report.reporterName.isEmpty ? 'a deleted account' : report.reporterName}',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => act(() => repo.resolveReport(report.id, remove: true)),
                  child: Text('Remove message', style: TextStyle(color: AppColors.danger)),
                ),
                TextButton(
                  onPressed: () => act(() => repo.resolveReport(report.id, remove: false)),
                  child: const Text('Keep message'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BlockedPeopleScreen extends StatelessWidget {
  const BlockedPeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = MessagingRepository();
    return _SafetyList<MessagingParticipant>(
      title: 'Blocked people',
      load: repo.fetchBlockedUsers,
      emptyIcon: Icons.block_rounded,
      emptyTitle: 'Nobody is blocked',
      emptyMessage: 'You can block someone from a chat with them.',
      itemBuilder: (context, person, act) => AppCard(
        child: Row(
          children: [
            MessagingAvatar(name: person.username, imageUrl: person.avatarUrl, size: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                person.username,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: () => act(() => repo.unblockUser(person.id)),
              child: const Text('Unblock'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyList<T> extends StatefulWidget {
  const _SafetyList({
    required this.title,
    required this.load,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final String title;
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext, T, void Function(Future<void> Function())) itemBuilder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;

  @override
  State<_SafetyList<T>> createState() => _SafetyListState<T>();
}

class _SafetyListState<T> extends State<_SafetyList<T>> {
  List<T>? _items;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final items = await widget.load();
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _act(Future<void> Function() work) async {
    if (_busy) return;
    _busy = true;
    final done = await tryChatAction(context, work);
    _busy = false;
    if (done && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(widget.title)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            if (_failed)
              EmptyCard(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load this',
                message: 'Check your connection and try again.',
                action: 'Try again',
                onAction: _load,
              )
            else if (items == null)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              EmptyCard(icon: widget.emptyIcon, title: widget.emptyTitle, message: widget.emptyMessage)
            else
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: widget.itemBuilder(context, item, _act),
                ),
          ],
        ),
      ),
    );
  }
}
