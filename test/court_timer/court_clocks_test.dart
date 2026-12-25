import 'package:ballchart/features/court_timer/court_clocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  void pass(int milliseconds) => now = now.add(Duration(milliseconds: milliseconds));
  setUp(() => now = DateTime(2026));

  test('countdown follows real time, also when nothing ticks', () {
    final clock = CountdownClock(const Duration(seconds: 24), now: () => now)..start();
    pass(10300);
    expect(clock.left, const Duration(milliseconds: 13700));
    clock.pause();
    pass(60000);
    expect(clock.left, const Duration(milliseconds: 13700));
    clock.start();
    pass(20000);
    expect(clock.left, Duration.zero);
    clock.reset(const Duration(seconds: 14));
    expect(clock.running, isFalse);
    expect(clock.left, const Duration(seconds: 14));
  });

  test('drill moves through work, rest and rounds', () {
    final drill = DrillClock(
      work: const Duration(seconds: 45),
      rest: const Duration(seconds: 15),
      rounds: 5,
      now: () => now,
    )..start();
    expect([drill.round, drill.resting, drill.left.inSeconds], [1, false, 45]);
    pass(45000);
    expect([drill.round, drill.resting, drill.left.inSeconds], [1, true, 15]);
    pass(15000);
    expect([drill.round, drill.resting, drill.left.inSeconds], [2, false, 45]);
    drill.pause();
    pass(500000);
    expect([drill.round, drill.resting, drill.left.inSeconds], [2, false, 45]);
    drill.start();
    pass(130000); // the phone was locked for two rounds
    expect([drill.round, drill.resting, drill.left.inSeconds], [4, false, 35]);
    pass(500000);
    expect(drill.finished, isTrue);
    expect([drill.round, drill.resting, drill.left], [5, false, Duration.zero]);
  });
}
