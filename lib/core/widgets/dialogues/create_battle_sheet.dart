import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';

import '../../../core/models/battle_model.dart';
import '../../../features/battle/viewmodel/battle_viewmodel.dart';
import '../../../features/management/viewmodel/academy_provider.dart';

/// Richer "schedule session" flow: title, format, roster size, notes, quick time presets.
/// Pass [existing] to edit a scheduled game.
String _staffNotesFromBattle(BattleModel? existing) {
  if (existing == null) return '';
  final desc = existing.description?.trim() ?? '';
  if (desc.isEmpty) return '';
  return desc
      .split('\n')
      .where((line) => !line.trim().toLowerCase().startsWith('title:'))
      .join('\n')
      .trim();
}

Future<void> showCreateBattleSheet(
  BuildContext hostContext, {
  BattleModel? existing,
}) async {
  final editing = existing != null;
  final primaryColor = AppColors.primary;
  final bgColor = AppColors.bg;
  final surfaceHigh = AppColors.surfaceAlt;
  final outlineColor = AppColors.textMuted;

  final titleCtrl = TextEditingController(text: existing?.metadata?['sessionTitle']?.toString() ?? '');
  final locationCtrl = TextEditingController(text: existing?.location ?? '');
  final notesCtrl = TextEditingController(text: _staffNotesFromBattle(existing));
  DateTime sessionTime = existing?.dateTime ?? DateTime.now().add(const Duration(hours: 2));
  String battleType = existing?.battleType ?? 'scrimmage_5v5';
  int maxParticipants = existing?.maxParticipants ?? 10;
  final tagState = <String, bool>{
    'League': false,
    'Scrimmage': true,
    'Home': false,
    'Film': false,
  };
  if (existing != null) {
    for (final raw in existing.tags) {
      final key = raw.trim().isEmpty
          ? ''
          : raw[0].toUpperCase() + raw.substring(1).toLowerCase();
      if (tagState.containsKey(key)) tagState[key] = true;
    }
  }

  final formats = <Map<String, dynamic>>[
    {'id': 'scrimmage_5v5', 'label': '5v5 scrimmage', 'icon': Icons.groups_outlined},
    {'id': 'scrimmage_3v3', 'label': '3v3', 'icon': Icons.groups_2_outlined},
    {'id': '1v1', 'label': '1v1', 'icon': Icons.person_outline},
    {'id': 'drills', 'label': 'Drill block', 'icon': Icons.fitness_center_outlined},
  ];

  await showModalBottomSheet<void>(
    context: hostContext,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          void bumpTime(Duration d) {
            setModalState(() {
              sessionTime = sessionTime.add(d);
            });
          }

          void presetTonight() {
            final now = DateTime.now();
            setModalState(() {
              sessionTime = DateTime(now.year, now.month, now.day, 19, 0).add(
                now.hour >= 19 ? const Duration(days: 1) : Duration.zero,
              );
            });
          }

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.92,
              ),
              decoration: BoxDecoration(
                color: surfaceHigh,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: outlineColor.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      children: [
                        Text(
                          'Schedule game',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Session name, format, and time — clearer for players and staff.',
                          style: TextStyle(color: outlineColor.withOpacity(0.95), fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: titleCtrl,
                          style: TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Session title (optional)',
                            labelStyle: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600),
                            hintText: 'e.g. Varsity vs East scrimmage',
                            hintStyle: TextStyle(color: outlineColor.withOpacity(0.45)),
                            filled: true,
                            fillColor: bgColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: locationCtrl,
                          style: TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Location',
                            labelStyle: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600),
                            hintText: 'Main gym, Court 2…',
                            hintStyle: TextStyle(color: outlineColor.withOpacity(0.45)),
                            filled: true,
                            fillColor: bgColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Format',
                          style: TextStyle(color: primaryColor, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: formats.map((f) {
                            final sel = battleType == f['id'];
                            return ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(f['icon'] as IconData?, size: 16, color: sel ? AppColors.onPrimary : outlineColor),
                                  const SizedBox(width: 6),
                                  Text(f['label'] as String),
                                ],
                              ),
                              selected: sel,
                              selectedColor: primaryColor,
                              backgroundColor: bgColor,
                              labelStyle: TextStyle(
                                color: sel ? AppColors.onPrimary : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              onSelected: (_) => setModalState(() => battleType = f['id'] as String),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text('Roster cap', style: TextStyle(color: outlineColor, fontSize: 12)),
                            Expanded(
                              child: Slider(
                                value: maxParticipants.toDouble(),
                                min: 2,
                                max: 24,
                                divisions: 22,
                                label: '$maxParticipants',
                                activeColor: primaryColor,
                                onChanged: (v) => setModalState(() => maxParticipants = v.round()),
                              ),
                            ),
                            Text('$maxParticipants', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${sessionTime.year}-${sessionTime.month.toString().padLeft(2, '0')}-${sessionTime.day.toString().padLeft(2, '0')}  '
                            '${sessionTime.hour.toString().padLeft(2, '0')}:${sessionTime.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text('Tap to pick date & time', style: TextStyle(color: outlineColor.withOpacity(0.85))),
                          trailing: Icon(Icons.calendar_month, color: primaryColor),
                          onTap: () async {
                            final now = DateTime.now();
                            final today = DateTime(now.year, now.month, now.day);
                            final date = await showDatePicker(
                              context: context,
                              initialDate: sessionTime.isBefore(today) ? today : sessionTime,
                              firstDate: today,
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date == null || !context.mounted) return;
                            final time = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(sessionTime),
                            );
                            if (time == null) return;
                            setModalState(() {
                              sessionTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              label: const Text('+1 h'),
                              onPressed: () => bumpTime(const Duration(hours: 1)),
                              backgroundColor: bgColor,
                            ),
                            ActionChip(
                              label: const Text('+3 h'),
                              onPressed: () => bumpTime(const Duration(hours: 3)),
                              backgroundColor: bgColor,
                            ),
                            ActionChip(
                              label: const Text('Tonight 7p'),
                              onPressed: presetTonight,
                              backgroundColor: bgColor,
                            ),
                            ActionChip(
                              label: const Text('+1 day'),
                              onPressed: () => bumpTime(const Duration(days: 1)),
                              backgroundColor: bgColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesCtrl,
                          maxLines: 3,
                          style: TextStyle(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Notes for staff',
                            labelStyle: TextStyle(color: outlineColor, fontSize: 11, fontWeight: FontWeight.w600),
                            hintText: 'Opponent, focus, jerseys…',
                            hintStyle: TextStyle(color: outlineColor.withOpacity(0.45)),
                            filled: true,
                            fillColor: bgColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('Tags', style: TextStyle(color: primaryColor, fontSize: 11, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: tagState.keys.map((k) {
                            return FilterChip(
                              label: Text(k),
                              selected: tagState[k]!,
                              onSelected: (v) => setModalState(() => tagState[k] = v),
                              selectedColor: primaryColor.withOpacity(0.35),
                              checkmarkColor: primaryColor,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () async {
                          if (locationCtrl.text.trim().isEmpty) {
                            AppMessenger.showSnackBar(context, 
                              SnackBar(content: Text('Add a location'), backgroundColor: AppColors.danger),
                            );
                            return;
                          }
                          // Allow a small grace window so "now + a few seconds" still schedules.
                          if (sessionTime.isBefore(DateTime.now().subtract(const Duration(seconds: 30)))) {
                            AppMessenger.showSnackBar(context, 
                              SnackBar(
                                content: Text('Pick a time in the future'),
                                backgroundColor: AppColors.danger,
                              ),
                            );
                            return;
                          }
                          // Read providers from the host (sheet context is disposed after pop).
                          final vm = hostContext.read<BattleViewmodel>();
                          final academyVm = hostContext.read<AcademyProvider>();
                          final tags = tagState.entries.where((e) => e.value).map((e) => e.key.toLowerCase()).toList();
                          final location = locationCtrl.text.trim();
                          final description = notesCtrl.text.trim();
                          final meta = {
                            'sessionTitle': titleCtrl.text.trim(),
                            'formatLabel': formats.firstWhere((e) => e['id'] == battleType, orElse: () => formats[0])['label'],
                          };
                          // Keep sheet open until create succeeds so errors don't lose the form.
                          try {
                            if (editing) {
                              await vm.updateBattle(
                                existing.id,
                                location: location,
                                dateTime: sessionTime,
                                battleType: battleType,
                                maxParticipants: maxParticipants,
                                description: description,
                                tags: tags,
                                metadata: meta,
                              );
                            } else {
                              await vm.createBattle(
                                location: location,
                                dateTime: sessionTime,
                                battleType: battleType,
                                maxParticipants: maxParticipants,
                                description: description,
                                tags: tags,
                                metadata: meta,
                              );
                            }
                            if (context.mounted) Navigator.pop(context);
                            try {
                              await vm.loadBattles();
                            } catch (_) {}
                            try {
                              await academyVm.loadCoachDashboard(force: true);
                            } catch (_) {}
                            if (hostContext.mounted) {
                              AppMessenger.showSnackBar(
                                hostContext,
                                SnackBar(
                                  content: Text(
                                    editing ? 'Game updated' : 'Game scheduled',
                                    style: TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w600),
                                  ),
                                  backgroundColor: primaryColor,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              AppMessenger.showSnackBar(
                                context,
                                SnackBar(
                                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                                  backgroundColor: AppColors.danger,
                                ),
                              );
                            }
                          }
                        },
                        child: Text(
                          editing ? 'Save changes' : 'Schedule game',
                          style: TextStyle(color: AppColors.onPrimary, fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
