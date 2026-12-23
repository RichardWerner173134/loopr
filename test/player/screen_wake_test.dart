import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/player/player_core.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/player/screen_wake.dart';

class SilentPlayer extends PlayerCore {
  SilentPlayer(ScreenWake screenWake) : super(screenWake: screenWake);

  @override
  Future<void> open() async {}
  @override
  Future<void> performPlay() async => reportPlaying();
  @override
  Future<void> performPause() async => reportPaused();
  @override
  Future<void> performSeek(
    Duration position, {
    required bool keepPlaying,
  }) async {}
  @override
  Future<void> performSetSpeed(double speed) async {}
  @override
  Future<void> release() async {}
  @override
  Widget? buildView(BuildContext context) => null;
}

void main() {
  late List<bool> switches;
  late ScreenWake screenWake;
  late SilentPlayer player;

  Future<SilentPlayer> readyPlayer() async {
    final player = SilentPlayer(screenWake);
    await player.markReady(duration: const Duration(seconds: 10));
    return player;
  }

  setUp(() async {
    switches = [];
    screenWake = ScreenWake((enabled) async => switches.add(enabled));
    player = await readyPlayer();
  });

  test('stays off until playback starts', () {
    expect(switches, isEmpty);
  });

  test('stays on through buffering and seeking', () async {
    await player.play();
    player.reportBuffering();
    await player.seek(const Duration(seconds: 2));
    player.reportPlaying();
    expect(switches, [true]);
  });

  final stoppingEvents = <String, Future<void> Function()>{
    'pause': () => player.pause(),
    'end': () async => player.reportEnded(),
    'error': () async => player.fail(PlayerErrorKind.unknown),
    'dispose': () => player.dispose(),
  };
  for (final MapEntry(key: name, value: stop) in stoppingEvents.entries) {
    test('is released on $name', () async {
      await player.play();
      await stop();
      expect(switches, [true, false]);
    });
  }

  test('disposing the previous player keeps the next one awake', () async {
    await player.play();
    final next = await readyPlayer();
    await next.play();
    await player.dispose();
    expect(switches, [true]);
    await next.pause();
    expect(switches, [true, false]);
  });

  test('a failing platform call does not disturb playback', () async {
    screenWake = ScreenWake((_) async => throw StateError('no window'));
    final player = await readyPlayer();
    await player.play();
    await pumpEventQueue();
    expect(player.state.value.status, PlayerStatus.playing);
  });
}
