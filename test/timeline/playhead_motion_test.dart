import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/timeline/playhead_motion.dart';

Duration ms(num n) => Duration(microseconds: (n * 1000).round());

class Playback {
  final motion = PlayheadMotion()..restartAt(Duration.zero);
  int time = 0;
  double position = 0;
  double speed = 1;
  Duration shown = Duration.zero;

  List<double> run(
    int milliseconds, {
    bool reports = true,
    bool isPlaying = true,
  }) {
    final steps = <double>[];
    final end = time + milliseconds;
    while (time < end) {
      time += 16;
      position += 16 * speed;
      final before = shown;
      shown = motion.advance(
        ms(time),
        reported: reports && time % 80 == 0 ? ms(position) : null,
        isPlaying: isPlaying,
      );
      steps.add((shown - before).inMicroseconds / 1000);
    }
    return steps;
  }

  double get error => shown.inMicroseconds / 1000 - position;
}

void main() {
  test('moves evenly between sparse reports', () {
    final playback = Playback()..run(1000);
    for (final step in playback.run(2000)) {
      expect(step, closeTo(16, 1));
    }
    expect(playback.error, closeTo(0, 5));
  });

  test('learns a new speed', () {
    final playback = Playback()..run(1000);
    playback.speed = 0.5;
    playback.run(1500);
    expect(playback.motion.speed, closeTo(0.5, 0.05));
    expect(playback.error, closeTo(0, 5));
  });

  test('seeks and loop restarts jump at once in both directions', () {
    final playback = Playback()..run(1000);
    playback.position += 30000;
    playback.run(80);
    expect(playback.error, closeTo(0, 20));
    playback.position -= 200;
    playback.run(80);
    expect(playback.error, closeTo(0, 20));
  });

  test('settles on the last report when reports stop', () {
    final playback = Playback()..run(960);
    final last = playback.position;
    playback.run(2000, reports: false);
    expect(playback.shown, ms(last));
    expect(playback.motion.isSettled, isTrue);
  });

  test('settles after a pause', () {
    final playback = Playback()..run(960);
    final last = playback.position;
    playback.run(1000, reports: false, isPlaying: false);
    expect(playback.shown, ms(last));
    expect(playback.motion.isSettled, isTrue);
  });
}
