import 'package:ballchart/core/widgets/app_ui.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/features/court_timer/court_clocks.dart';

/// BallChart Pro — Court Clock, Shot-Clock & Practice Drill Interval Studio
class CourtTimerScreen extends StatefulWidget {
  final bool showAppBar;
  const CourtTimerScreen({super.key, this.showAppBar = false});

  @override
  State<CourtTimerScreen> createState() => _CourtTimerScreenState();
}

class _CourtTimerScreenState extends State<CourtTimerScreen> {
  int _mode = 0; // 0 = Shot Clock & Scoreboard, 1 = Drill Interval Timer

  Timer? _ticker;
  bool _awake = false;
  String _shown = '';

  final _shot = CountdownClock(const Duration(seconds: 24));
  int get _shotClockTenths => (_shot.left.inMilliseconds / 100).ceil();
  bool get _shotRunning => _shot.running;

  // Scrimmage scoreboard state
  int _homeScore = 0;
  int _awayScore = 0;
  int _quarter = 1;

  // Drill interval timer state
  int _selectedPresetIndex = 0;
  late DrillClock _drill;
  (int, bool) _drillPhase = (1, false);
  bool get _drillRunning => _drill.running;
  bool get _isRestPhase => _drill.resting;
  int get _currentRound => _drill.round;
  int get _drillSecondsLeft => (_drill.left.inMilliseconds / 1000).ceil();

  static const List<_DrillPreset> _presets = [
    _DrillPreset(
      name: '3-Point Shooting Circuit',
      workSeconds: 45,
      restSeconds: 15,
      rounds: 5,
      focus: 'Perimeter Catch & Shoot',
    ),
    _DrillPreset(
      name: 'Full-Court Transition',
      workSeconds: 60,
      restSeconds: 20,
      rounds: 4,
      focus: 'Fast Break & Conditioning',
    ),
    _DrillPreset(
      name: 'Defensive Slide Shell',
      workSeconds: 30,
      restSeconds: 15,
      rounds: 6,
      focus: 'Closeouts & Lateral Speed',
    ),
    _DrillPreset(
      name: 'Clutch Free Throws',
      workSeconds: 90,
      restSeconds: 20,
      rounds: 3,
      focus: 'Pressure Routine',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _drill = _newDrill(0);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_awake) WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  // ---- Ticking ----

  /// Redraws while a clock runs and keeps the screen on for that time.
  void _syncTicker() {
    final active = _shot.running || _drill.running;
    if (active) {
      _ticker ??= Timer.periodic(const Duration(milliseconds: 50), (_) => _onTick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
    if (active == _awake) return;
    _awake = active;
    WakelockPlus.toggle(enable: active).catchError((_) {});
  }

  void _onTick() {
    if (_shot.running && _shot.left == Duration.zero) {
      _shot.pause();
      HapticFeedback.heavyImpact();
    }
    if (_drill.running) {
      final phase = (_drill.round, _drill.resting);
      if (_drill.finished) {
        _drill.pause();
        HapticFeedback.heavyImpact();
      } else if (phase != _drillPhase) {
        HapticFeedback.mediumImpact();
      }
      _drillPhase = phase;
    }
    _syncTicker();
    if (_shown != _face) setState(() => _shown = _face);
  }

  String get _face =>
      '$_shotClockTenths $_shotRunning $_drillSecondsLeft $_isRestPhase $_currentRound $_drillRunning';

  // ---- Shot Clock Controls ----
  void _toggleShotClock() {
    HapticFeedback.lightImpact();
    setState(() {
      if (_shot.running) {
        _shot.pause();
      } else {
        if (_shot.left == Duration.zero) _shot.reset(const Duration(seconds: 24));
        _shot.start();
      }
    });
    _syncTicker();
  }

  void _resetShotClock(int seconds) {
    HapticFeedback.selectionClick();
    setState(() => _shot.reset(Duration(seconds: seconds)));
    _syncTicker();
  }

  // ---- Drill Interval Controls ----
  static DrillClock _newDrill(int idx) {
    final preset = _presets[idx];
    return DrillClock(
      work: Duration(seconds: preset.workSeconds),
      rest: Duration(seconds: preset.restSeconds),
      rounds: preset.rounds,
    );
  }

  void _selectPreset(int idx) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPresetIndex = idx;
      _drill = _newDrill(idx);
      _drillPhase = (1, false);
    });
    _syncTicker();
  }

  void _toggleDrillTimer() {
    HapticFeedback.lightImpact();
    if (_drill.finished) _selectPreset(_selectedPresetIndex);
    setState(() => _drill.running ? _drill.pause() : _drill.start());
    _syncTicker();
  }

  String _formatShotClock() {
    final secs = _shotClockTenths ~/ 10;
    final tenths = _shotClockTenths % 10;
    if (secs < 10) {
      return '$secs.$tenths';
    }
    return secs.toString().padLeft(2, '0');
  }

  String _formatMMSS(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Court clock'),
          const SizedBox(height: 16),

          // Segmented Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _buildSegmentTab(0, 'Shot clock'),
                _buildSegmentTab(1, 'Drill intervals'),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (_mode == 0) _buildShotClockView() else _buildDrillView(),
        ],
      ),
    );

    if (widget.showAppBar) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          title: const Text('Court clock'),
        ),
        body: content,
      );
    }

    return Container(
      color: AppColors.canvas,
      child: content,
    );
  }

  Widget _buildSegmentTab(int idx, String title) {
    final active = _mode == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _mode = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? AppColors.surfaceRaised : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? AppColors.inkPrimary : AppColors.inkMuted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShotClockView() {
    final bool isUrgent = _shotClockTenths <= 50;

    return Column(
      children: [
        // Carbon Shot Clock Display Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _shotRunning ? 'Running' : 'Ready',
                    style: TextStyle(
                      color: _shotRunning
                          ? AppColors.primary
                          : AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _shotRunning
                          ? AppColors.primary
                          : AppColors.fg(0.22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _formatShotClock(),
                style: TextStyle(
                  color: isUrgent ? AppColors.danger : AppColors.textPrimary,
                  fontSize: 78,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _toggleShotClock,
                        icon: Icon(_shotRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded),
                        label: Text(_shotRunning ? 'Pause' : 'Start clock'),),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () => _resetShotClock(24),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          padding: EdgeInsets.zero,
                          side: BorderSide(color: AppColors.fg(0.22)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('24s',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () => _resetShotClock(14),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          padding: EdgeInsets.zero,
                          side: BorderSide(color: AppColors.fg(0.22)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('14s',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Scrimmage Scoreboard Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Scoreboard',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setState(
                            () => _quarter = _quarter >= 4 ? 1 : _quarter + 1),
                        child: Text('Quarter $_quarter',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                      IconButton(
                        tooltip: 'Reset scores',
                        onPressed: () => setState(() {
                          _homeScore = 0;
                          _awayScore = 0;
                          _quarter = 1;
                        }),
                        icon: Icon(Icons.refresh_rounded,
                            size: 18, color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildTeamScoreColumn(
                      label: 'Home',
                      score: _homeScore,
                      accent: AppColors.primary,
                      onAdd: (pts) => setState(() => _homeScore += pts),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 110,
                    color: AppColors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  Expanded(
                    child: _buildTeamScoreColumn(
                      label: 'Away',
                      score: _awayScore,
                      accent: AppColors.textPrimary,
                      onAdd: (pts) => setState(() => _awayScore += pts),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTeamScoreColumn({
    required String label,
    required int score,
    required Color accent,
    required ValueChanged<int> onAdd,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.inkMuted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$score',
          style: TextStyle(
            color: accent,
            fontSize: 44,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [1, 2, 3].map((pts) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onAdd(pts);
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '+$pts',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDrillView() {
    final preset = _presets[_selectedPresetIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Active Drill Timer Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _isRestPhase
                ? Color.alphaBlend(AppColors.success.withValues(alpha: 0.16), AppColors.surface)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isRestPhase ? 'Rest phase' : 'Work phase',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  Text(
                    'Round $_currentRound of ${preset.rounds}',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _formatMMSS(_drillSecondsLeft),
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 66,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                preset.name,
                style: TextStyle(
                  color: AppColors.textPrimary.withValues(alpha: 0.78),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _toggleDrillTimer,
                        icon: Icon(_drillRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded),
                        label: Text(_drillRunning ? 'Pause drill' : 'Start drill'),),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => _selectPreset(_selectedPresetIndex),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          padding: EdgeInsets.zero,
                          side: BorderSide(color: AppColors.fg(0.22)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Reset',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Practice presets',
          style: TextStyle(
            color: AppColors.inkPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(_presets.length, (i) {
          final p = _presets[i];
          final selected = i == _selectedPresetIndex;
          return GestureDetector(
            onTap: () => _selectPreset(i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primarySoft
                          : AppColors.canvas,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.fitness_center_rounded,
                      color: selected ? AppColors.primary : AppColors.inkMuted,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${p.focus} · ${p.rounds} rounds',
                          style: TextStyle(
                            color: AppColors.inkMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${p.workSeconds}s / ${p.restSeconds}s',
                    style: TextStyle(
                      color: selected ? AppColors.primary : AppColors.inkPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _DrillPreset {
  final String name;
  final int workSeconds;
  final int restSeconds;
  final int rounds;
  final String focus;

  const _DrillPreset({
    required this.name,
    required this.workSeconds,
    required this.restSeconds,
    required this.rounds,
    required this.focus,
  });
}
