/// Clocks that measure real time. A screen may tick late or pause while the app
/// is in the background; the time shown stays right.
class CountdownClock {
  CountdownClock(this._left, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  Duration _left;
  DateTime? _endsAt;

  bool get running => _endsAt != null;

  Duration get left {
    final end = _endsAt;
    if (end == null) return _left;
    final rest = end.difference(_now());
    return rest.isNegative ? Duration.zero : rest;
  }

  void start() => _endsAt ??= _now().add(_left);

  void pause() {
    _left = left;
    _endsAt = null;
  }

  void reset(Duration value) {
    _endsAt = null;
    _left = value;
  }
}

/// Work and rest rounds of one drill.
class DrillClock {
  DrillClock({
    required this.work,
    required this.rest,
    required this.rounds,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration work;
  final Duration rest;
  final int rounds;
  final DateTime Function() _now;

  Duration _before = Duration.zero;
  DateTime? _startedAt;

  Duration get _total => work * rounds + rest * (rounds - 1);

  Duration get _elapsed {
    final started = _startedAt;
    final value = started == null ? _before : _before + _now().difference(started);
    return value > _total ? _total : value;
  }

  bool get running => _startedAt != null;
  bool get finished => _elapsed >= _total;

  int get round => finished ? rounds : _elapsed.inMicroseconds ~/ (work + rest).inMicroseconds + 1;

  Duration get _intoRound => _elapsed - (work + rest) * (round - 1);

  bool get resting => !finished && _intoRound >= work;

  Duration get left {
    if (finished) return Duration.zero;
    return resting ? work + rest - _intoRound : work - _intoRound;
  }

  void start() => _startedAt ??= _now();

  void pause() {
    _before = _elapsed;
    _startedAt = null;
  }
}
