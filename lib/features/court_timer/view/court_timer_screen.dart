import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ballchart/core/constants/colors.dart';

/// BallChart Pro — Court Clock, Shot-Clock & Practice Drill Interval Studio
class CourtTimerScreen extends StatefulWidget {
  final bool showAppBar;
  const CourtTimerScreen({super.key, this.showAppBar = false});

  @override
  State<CourtTimerScreen> createState() => _CourtTimerScreenState();
}

class _CourtTimerScreenState extends State<CourtTimerScreen> {
  int _mode = 0; // 0 = Shot Clock & Scoreboard, 1 = Drill Interval Timer

  // Shot clock state (tenths of a second for crisp display)
  int _shotClockTenths = 240; // 24.0s
  bool _shotRunning = false;
  Timer? _shotTimer;

  // Scrimmage scoreboard state
  int _homeScore = 0;
  int _awayScore = 0;
  int _quarter = 1;

  // Drill interval timer state
  int _selectedPresetIndex = 0;
  bool _drillRunning = false;
  bool _isRestPhase = false;
  int _currentRound = 1;
  int _drillSecondsLeft = 45;
  Timer? _drillTimer;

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
  void dispose() {
    _shotTimer?.cancel();
    _drillTimer?.cancel();
    super.dispose();
  }

  // ---- Shot Clock Controls ----
  void _toggleShotClock() {
    HapticFeedback.lightImpact();
    if (_shotRunning) {
      _shotTimer?.cancel();
      setState(() => _shotRunning = false);
      return;
    }
    if (_shotClockTenths <= 0) {
      _shotClockTenths = 240;
    }
    setState(() => _shotRunning = true);
    _shotTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_shotClockTenths <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _shotClockTenths = 0;
          _shotRunning = false;
        });
      } else {
        setState(() => _shotClockTenths--);
      }
    });
  }

  void _resetShotClock(int seconds) {
    HapticFeedback.selectionClick();
    _shotTimer?.cancel();
    setState(() {
      _shotRunning = false;
      _shotClockTenths = seconds * 10;
    });
  }

  // ---- Drill Interval Controls ----
  void _selectPreset(int idx) {
    HapticFeedback.selectionClick();
    _drillTimer?.cancel();
    final preset = _presets[idx];
    setState(() {
      _selectedPresetIndex = idx;
      _drillRunning = false;
      _isRestPhase = false;
      _currentRound = 1;
      _drillSecondsLeft = preset.workSeconds;
    });
  }

  void _toggleDrillTimer() {
    HapticFeedback.lightImpact();
    if (_drillRunning) {
      _drillTimer?.cancel();
      setState(() => _drillRunning = false);
      return;
    }
    setState(() => _drillRunning = true);
    _drillTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final preset = _presets[_selectedPresetIndex];
      if (_drillSecondsLeft > 1) {
        setState(() => _drillSecondsLeft--);
      } else {
        HapticFeedback.mediumImpact();
        if (!_isRestPhase) {
          if (_currentRound >= preset.rounds) {
            timer.cancel();
            HapticFeedback.heavyImpact();
            setState(() {
              _drillSecondsLeft = 0;
              _drillRunning = false;
            });
          } else {
            setState(() {
              _isRestPhase = true;
              _drillSecondsLeft = preset.restSeconds;
            });
          }
        } else {
          setState(() {
            _isRestPhase = false;
            _currentRound++;
            _drillSecondsLeft = preset.workSeconds;
          });
        }
      }
    });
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
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Editorial Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'COURT CLOCK STUDIO',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Sideline Practice Tools',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Q$_quarter',
                  style: const TextStyle(
                    color: AppColors.inkPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Segmented Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _buildSegmentTab(0, 'Shot Clock & Score'),
                _buildSegmentTab(1, 'Drill Intervals'),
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
          title: const Text('Court Clock Studio'),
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
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.carbon.withValues(alpha: 0.06),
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
              fontWeight: FontWeight.w800,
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
            color: AppColors.carbon,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.carbon.withValues(alpha: 0.16),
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
                    _shotRunning ? 'LIVE SHOT CLOCK' : 'SHOT CLOCK READY',
                    style: TextStyle(
                      color: _shotRunning
                          ? const Color(0xFFFFB284)
                          : Colors.white54,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _shotRunning
                          ? AppColors.primary
                          : Colors.white24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _formatShotClock(),
                style: TextStyle(
                  color: isUrgent ? const Color(0xFFFF4D4F) : Colors.white,
                  fontSize: 78,
                  fontWeight: FontWeight.w900,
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
                        label: Text(_shotRunning ? 'Pause' : 'Start Clock'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () => _resetShotClock(24),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('24s',
                            style: TextStyle(fontWeight: FontWeight.w800)),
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
                          foregroundColor: const Color(0xFFFFB284),
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('14s',
                            style: TextStyle(fontWeight: FontWeight.w800)),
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
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Scrimmage Scoreboard',
                    style: TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setState(
                            () => _quarter = _quarter >= 4 ? 1 : _quarter + 1),
                        child: Text('Next Qtr (Q$_quarter)',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                      IconButton(
                        tooltip: 'Reset Scores',
                        onPressed: () => setState(() {
                          _homeScore = 0;
                          _awayScore = 0;
                          _quarter = 1;
                        }),
                        icon: const Icon(Icons.refresh_rounded,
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
                      label: 'HOME',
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
                      label: 'AWAY',
                      score: _awayScore,
                      accent: AppColors.carbon,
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
          style: const TextStyle(
            color: AppColors.inkMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$score',
          style: TextStyle(
            color: accent,
            fontSize: 44,
            fontWeight: FontWeight.w900,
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
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '+$pts',
                    style: const TextStyle(
                      color: AppColors.inkPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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
            color: _isRestPhase ? const Color(0xFF064E3B) : AppColors.carbon,
            borderRadius: BorderRadius.circular(24),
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
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isRestPhase ? 'REST PHASE' : 'WORK PHASE',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  Text(
                    'ROUND $_currentRound / ${preset.rounds}',
                    style: const TextStyle(
                      color: Color(0xFFFFB284),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _formatMMSS(_drillSecondsLeft),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 66,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                preset.name,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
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
                        label: Text(_drillRunning ? 'Pause Drill' : 'Start Drill'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => _selectPreset(_selectedPresetIndex),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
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

        const Text(
          'Practice Presets',
          style: TextStyle(
            color: AppColors.inkPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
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
                          style: const TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${p.focus} · ${p.rounds} rounds',
                          style: const TextStyle(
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
                      fontWeight: FontWeight.w800,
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
