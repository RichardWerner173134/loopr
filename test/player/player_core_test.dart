import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/player/player_core.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/player/screen_wake.dart';

class RecordingPlayer extends PlayerCore {
  RecordingPlayer(this.time)
    : super(clock: () => time.now, screenWake: ScreenWake((_) async {}));

  final FakeTime time;
  final calls = <String>[];
  Object? openError;

  @override
  Future<void> open() async {
    if (openError case final error?) throw error;
  }

  @override
  Future<void> performPlay() async => calls.add('play');
  @override
  Future<void> performPause() async => calls.add('pause');
  @override
  Future<void> performSeek(
    Duration position, {
    required bool keepPlaying,
  }) async => calls.add('seek ${position.inMilliseconds} $keepPlaying');
  @override
  Future<void> performSetSpeed(double speed) async => calls.add('speed $speed');
  @override
  Future<void> release() async => calls.add('release');
  @override
  Widget? buildView(BuildContext context) => null;
}

class FakeTime {
  Duration now = Duration.zero;
  void advance(int milliseconds) => now += Duration(milliseconds: milliseconds);
}

void main() {
  late FakeTime time;
  late RecordingPlayer player;

  Duration ms(int value) => Duration(milliseconds: value);

  Future<void> becomeReady({int durationMs = 10000}) => player.markReady(
    duration: ms(durationMs),
    speeds: const [0.5, 0.75, 1.0, 1.5],
  );

  Future<void> startPlaying() async {
    await becomeReady();
    await player.play();
    player.reportPlaying();
    player.calls.clear();
  }

  setUp(() {
    time = FakeTime();
    player = RecordingPlayer(time);
  });

  test('queued commands run once ready, latest value wins', () async {
    await player.play();
    await player.seek(ms(1000));
    await player.seek(ms(99000));
    await player.setSpeed(0.5);
    await player.setSpeed(0.7);
    expect(player.calls, isEmpty);
    await becomeReady();
    expect(player.calls, ['speed 0.75', 'seek 10000 true', 'play']);
  });

  test('pause before ready cancels queued play', () async {
    await player.play();
    await player.pause();
    await becomeReady();
    expect(player.calls, isEmpty);
    expect(player.state.value.status, PlayerStatus.ready);
  });

  test('seek clamps to the media range', () async {
    await becomeReady();
    await player.seek(ms(-5));
    await player.seek(ms(10001));
    expect(player.calls, ['seek 0 false', 'seek 10000 false']);
    expect(player.position.value, ms(10000));
  });

  test('unknown duration only clamps the lower bound', () {
    expect(clampPosition(ms(500), Duration.zero), ms(500));
    expect(clampPosition(ms(-500), Duration.zero), Duration.zero);
  });

  test('speed snaps to the nearest available value', () async {
    await becomeReady();
    await player.setSpeed(5);
    expect(player.state.value.speed, 1.5);
    await player.setSpeed(0.1);
    expect(player.state.value.speed, 0.5);
    await player.setSpeed(double.nan);
    expect(player.state.value.speed, 0.5);
  });

  test('requested speed is applied when it becomes available later', () async {
    await player.setSpeed(0.5);
    await player.markReady(duration: ms(1000), speeds: const [1.0]);
    expect(player.state.value.speed, 1.0);
    player.reportAvailableSpeeds(const [0.5, 1.0]);
    expect(player.state.value.speed, 0.5);
    expect(player.calls, ['speed 0.5']);
  });

  test('stale positions after a loop seek are ignored', () async {
    await startPlaying();
    player.reportPosition(ms(2300));
    await player.seek(ms(2000));
    time.advance(20);
    player.reportPosition(ms(2320));
    expect(player.position.value, ms(2000));
    player.reportPosition(ms(2010));
    expect(player.position.value, ms(2010));
    player.reportPosition(ms(2320));
    expect(player.position.value, ms(2320));
  });

  test('positions are accepted again when a seek never settles', () async {
    await startPlaying();
    await player.seek(ms(2000));
    time.advance(3000);
    player.reportPosition(ms(8000));
    expect(player.position.value, ms(8000));
  });

  test('end reached just before a loop seek does not stop playback', () async {
    await startPlaying();
    await player.seek(ms(1000));
    player.reportEnded();
    expect(player.state.value.status, PlayerStatus.playing);
    expect(player.position.value, ms(1000));
  });

  test('play after the end restarts from the beginning', () async {
    await startPlaying();
    player.reportEnded();
    expect(player.state.value.status, PlayerStatus.ended);
    expect(player.position.value, ms(10000));
    await player.play();
    expect(player.calls, ['seek 0 true', 'play']);
  });

  test('seek after the end stays paused', () async {
    await startPlaying();
    player.reportEnded();
    await player.seek(ms(1000));
    expect(player.calls, ['seek 1000 false']);
    expect(player.state.value.status, PlayerStatus.paused);
  });

  test(
    'paused reports right after play are ignored, later ones count',
    () async {
      await startPlaying();
      player.reportPaused();
      expect(player.state.value.status, PlayerStatus.playing);
      time.advance(600);
      player.reportPaused();
      expect(player.state.value.status, PlayerStatus.paused);
    },
  );

  test('buffering while paused stays paused', () async {
    await becomeReady();
    player.reportBuffering();
    expect(player.state.value.status, PlayerStatus.ready);
  });

  test('open failure becomes an error state and commands do nothing', () async {
    player.openError = StateError('broken');
    await player.load();
    expect(player.state.value.status, PlayerStatus.error);
    expect(player.state.value.error, PlayerErrorKind.unknown);
    await player.play();
    await player.seek(ms(1));
    await becomeReady();
    expect(player.calls, isEmpty);
  });

  test('commands and reports after dispose are ignored', () async {
    await becomeReady();
    await player.dispose();
    await player.dispose();
    await player.play();
    player.reportPosition(ms(1));
    player.fail(PlayerErrorKind.unknown);
    expect(player.calls, ['release']);
  });
}
