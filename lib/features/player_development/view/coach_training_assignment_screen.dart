import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';

import 'package:ballchart/core/constants/relentless_program.dart';
import 'package:ballchart/core/models/development_models.dart';
import 'package:ballchart/core/repositories/development_repository.dart';
import 'package:ballchart/core/utils/coach_player_resolver.dart';
import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/features/player_development/view/coach_monthly_report_screen.dart';

/// Coach/admin: assign training. Monthly PDF is opened from the app bar (PDF icon).
class CoachTrainingAssignmentScreen extends StatefulWidget {
  const CoachTrainingAssignmentScreen({super.key});

  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surfaceAlt;
  static Color get outlineColor => AppColors.textMuted;

  @override
  State<CoachTrainingAssignmentScreen> createState() => _CoachTrainingAssignmentScreenState();
}

class _CoachTrainingAssignmentScreenState extends State<CoachTrainingAssignmentScreen> {
  final DevelopmentRepository _repo = DevelopmentRepository();
  TrainingCatalogDto? _catalog;
  List<TrainingAssignmentDto> _assignments = [];
  String? _selectedPlayerId;
  static const String _customDrillSentinel = '__custom_training__';

  String _focus = '';
  String _drill = '';
  String _intent = 'training';
  final _notes = TextEditingController();
  final _customDrill = TextEditingController();
  int _points = 10;
  DateTime? _due;
  bool _loading = true;
  bool _saving = false;

  bool get _isCustomDrill => _drill == _customDrillSentinel;

  String get _resolvedDrillName {
    if (_isCustomDrill) return _customDrill.text.trim();
    return _drill.trim();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _notes.dispose();
    _customDrill.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final academy = context.read<AcademyProvider>();
    try {
      if (academy.coachDashboard == null) {
        await academy.loadCoachDashboard(force: true);
      }
      if (coachAssignablePlayers(academy).isEmpty && academy.academy.teams.isEmpty) {
        try {
          await academy.loadAdminOverview(force: true);
        } catch (_) {
          // Coach-only accounts may not have admin overview access.
        }
      }
      final cat = await _repo.fetchCatalog();
      if (!mounted) return;
      final focusOpts = RelentlessProgram.mergedFocusOptions(cat.focusAreas);
      setState(() {
        _catalog = cat;
        if (focusOpts.isNotEmpty) _focus = focusOpts.first;
        if (cat.drillTemplates.isNotEmpty) {
          _drill = cat.drillTemplates.first;
        } else {
          _drill = _customDrillSentinel;
        }
        _loading = false;
      });
      if (_selectedPlayerId != null) {
        await _loadAssignments();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
        AppMessenger.showSnackBar(context, 
          SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _loadAssignments() async {
    final pid = _selectedPlayerId;
    if (pid == null || pid.isEmpty) return;
    final list = await _repo.fetchAssignmentsForPlayer(pid);
    if (mounted) setState(() => _assignments = list);
  }

  List<MapEntry<String, String>> _players(AcademyProvider academy) => coachAssignablePlayers(academy);

  Future<void> _submit() async {
    final pid = _selectedPlayerId;
    if (pid == null || pid.isEmpty) {
      AppMessenger.showSnackBar(context, 
        const SnackBar(content: Text('Select a player')),
      );
      return;
    }
    if (_focus.isEmpty || _drill.isEmpty) {
      AppMessenger.showSnackBar(context, 
        const SnackBar(content: Text('Choose focus area and drill')),
      );
      return;
    }
    final drillName = _resolvedDrillName;
    if (drillName.isEmpty) {
      AppMessenger.showSnackBar(
        context,
        const SnackBar(content: Text('Enter a custom training name')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _repo.createAssignment(
        playerId: pid,
        focusArea: _focus,
        drillName: drillName,
        sessionIntent: _intent,
        dueAt: _due,
        notes: _notes.text.trim(),
        pointsValue: _points,
      );
      _notes.clear();
      _customDrill.clear();
      await _loadAssignments();
      if (mounted) {
        AppMessenger.showSnackBar(context, 
          const SnackBar(content: Text('Training assigned')),
        );
      }
    } catch (e) {
      if (mounted) {
        AppMessenger.showSnackBar(context, 
          SnackBar(content: Text('$e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CoachTrainingAssignmentScreen.bgColor,
      appBar: AppBar(
        backgroundColor: CoachTrainingAssignmentScreen.bgColor,
        title: Text(
          'Assign training',
        ),
        actions: [
          IconButton(
            tooltip: 'Monthly PDF report',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const CoachMonthlyReportScreen(),
                ),
              );
            },
            icon: Icon(Icons.picture_as_pdf_outlined, color: CoachTrainingAssignmentScreen.primaryColor),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: CoachTrainingAssignmentScreen.primaryColor))
          : Consumer<AcademyProvider>(
              builder: (context, academy, _) {
                final players = _players(academy);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 32),
                  children: [
                    if (players.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: EmptyCard(
                          icon: Icons.groups_rounded,
                          title: 'No players yet',
                          message: 'Add players to a team first, then assign them training here.',
                        ),
                      ),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _selectedPlayerId != null &&
                              players.any((e) => e.key == _selectedPlayerId)
                          ? _selectedPlayerId
                          : null,
                      dropdownColor: CoachTrainingAssignmentScreen.surfaceHigh,
                      decoration: _inputDecoration('Player'),
                      items: players
                          .map(
                            (e) => DropdownMenuItem(value: e.key, child: Text(e.value, style: TextStyle(color: AppColors.textPrimary))),
                          )
                          .toList(),
                      onChanged: (v) async {
                        setState(() => _selectedPlayerId = v);
                        await _loadAssignments();
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_catalog != null) ...[
                      DropdownButtonFormField<String>(
                      isExpanded: true,
                        value: () {
                          final opts = RelentlessProgram.mergedFocusOptions(_catalog!.focusAreas);
                          if (opts.isEmpty) return null;
                          return opts.contains(_focus) ? _focus : opts.first;
                        }(),
                        dropdownColor: CoachTrainingAssignmentScreen.surfaceHigh,
                        decoration: _inputDecoration('Development area'),
                        items: RelentlessProgram.mergedFocusOptions(_catalog!.focusAreas)
                            .map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: AppColors.textPrimary))))
                            .toList(),
                        onChanged: (v) => setState(() => _focus = v ?? ''),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                      isExpanded: true,
                        value: () {
                          final drills = _catalog!.drillTemplates;
                          if (_drill == _customDrillSentinel) return _customDrillSentinel;
                          if (drills.contains(_drill)) return _drill;
                          return drills.isNotEmpty ? drills.first : _customDrillSentinel;
                        }(),
                        dropdownColor: CoachTrainingAssignmentScreen.surfaceHigh,
                        decoration: _inputDecoration('Drill'),
                        items: [
                          ..._catalog!.drillTemplates.map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(e, style: TextStyle(color: AppColors.textPrimary)),
                            ),
                          ),
                          DropdownMenuItem(
                            value: _customDrillSentinel,
                            child: Text('Custom training', style: TextStyle(color: AppColors.textPrimary)),
                          ),
                        ],
                        onChanged: (v) => setState(() => _drill = v ?? ''),
                      ),
                      if (_isCustomDrill) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _customDrill,
                          style: TextStyle(color: AppColors.textPrimary),
                          textCapitalization: TextCapitalization.sentences,
                          decoration: _inputDecoration('Custom training name'),
                        ),
                      ],
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _intent,
                      dropdownColor: CoachTrainingAssignmentScreen.surfaceHigh,
                      decoration: _inputDecoration('Purpose'),
                      items: [
                        DropdownMenuItem(value: 'training', child: Text('Training', style: TextStyle(color: AppColors.textPrimary))),
                        DropdownMenuItem(value: 'game_prep', child: Text('Game prep', style: TextStyle(color: AppColors.textPrimary))),
                        DropdownMenuItem(value: 'other', child: Text('Other', style: TextStyle(color: AppColors.textPrimary))),
                      ],
                      onChanged: (v) => setState(() => _intent = v ?? 'training'),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _due ?? DateTime.now(),
                          firstDate: DateTime.now().subtract(const Duration(days: 1)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (d != null) setState(() => _due = d);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Due date (optional)',
                          suffixIcon: Icon(Icons.calendar_today_rounded, size: 20),
                        ),
                        isEmpty: _due == null,
                        child: _due == null
                            ? null
                            : Text(
                                formatGameTime(_due!).split(',').first,
                                style: TextStyle(color: AppColors.textPrimary, fontSize: 16),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notes,
                      style: TextStyle(color: AppColors.textPrimary),
                      maxLines: 2,
                      decoration: _inputDecoration('Notes for the player'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text('Points', style: TextStyle(color: AppColors.textSecondary)),
                        Expanded(
                          child: Slider(
                            value: _points.toDouble(),
                            min: 5,
                            max: 50,
                            divisions: 9,
                            label: '$_points',
                            activeColor: CoachTrainingAssignmentScreen.primaryColor,
                            onChanged: (v) => setState(() => _points = v.round()),
                          ),
                        ),
                        Text('$_points', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                            )
                          : const Text('Assign training'),),
                    const SizedBox(height: 32),
                    const SectionHeader('Assigned training'),
                    const SizedBox(height: 8),
                    if (_assignments.isEmpty)
                      Text(
                        _selectedPlayerId == null ? 'Choose a player to see their training.' : 'Nothing assigned yet.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                      )
                    else
                      ...() {
                        final map = <String, List<TrainingAssignmentDto>>{};
                        for (final a in _assignments.take(40)) {
                          map.putIfAbsent(a.focusArea, () => []).add(a);
                        }
                        final keys = map.keys.toList()..sort(RelentlessProgram.compareAreaKeys);
                        final widgets = <Widget>[];
                        for (final k in keys) {
                          widgets.add(
                            Padding(
                              padding: const EdgeInsets.only(top: 10, bottom: 8),
                              child: Text(
                                k.displayCase,
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ),
                          );
                          for (final a in map[k]!) {
                            widgets.add(
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: AppCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          a.drillName,
                                          style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      StatusPill(
                                        a.status == 'completed' ? 'Done' : 'To do',
                                        color: a.status == 'completed' ? AppColors.success : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                        return widgets;
                      }(),
                  ],
                );
              },
            ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      labelText: hint,);
  }
}
