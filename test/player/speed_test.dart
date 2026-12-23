import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/player/local_player.dart';
import 'package:loopr/player/player_core.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/player/screen_wake.dart';

class SlowSpeedPlayer extends PlayerCore {
  SlowSpeedPlayer()
    : super(
        initialSpeeds: localPlayerSpeeds,
        screenWake: ScreenWake((_) async {}),
      );

  final sentSpeeds = <double>[];
  final _pending = <Completer<void>>[];

  void finishCurrent() => _pending.removeAt(0).complete();
  void failCurrent() => _pending.removeAt(0).completeError(StateError('lost'));
  int get pendingCount => _pending.length;

  @override
  Future<void> open() async {}
  @override
  Future<void> performPlay() async {}
  @override
  Future<void> performPause() async {}
  @override
  Future<void> performSeek(
    Duration position, {
    required bool keepPlaying,
  }) async {}
  @override
  Future<void> performSetSpeed(double speed) {
    sentSpeeds.add(speed);
    final completer = Completer<void>();
    _pending.add(completer);
    return completer.future;
  }

  @override
  Future<void> release() async {}
  @override
  Widget? buildView(BuildContext context) => null;
}

void main() {
  group('local speeds', () {
    test('cover every hundredth from 0.25 to 1.50', () {
      expect(localPlayerSpeeds, hasLength(126));
      expect(localPlayerSpeeds.first, 0.25);
      expect(localPlayerSpeeds.last, 1.5);
      expect(localPlayerSpeeds, contains(1.0));
    });

    test('equal their two-digit notation exactly', () {
      for (final speed in localPlayerSpeeds) {
        expect(double.parse(speed.toStringAsFixed(2)), speed);
      }
    });
  });

  group('dragging', () {
    late SlowSpeedPlayer player;

    setUp(() async {
      player = SlowSpeedPlayer();
      await player.markReady(duration: const Duration(minutes: 1));
    });

    test('state shows the snapped value exactly and at once', () {
      unawaited(player.setSpeed(0.8649));
      expect(player.state.value.speed, 0.86);
      expect(player.state.value.status, PlayerStatus.ready);
    });

    test('sends one value at a time and ends on the last one', () async {
      for (var hundredths = 99; hundredths >= 50; hundredths--) {
        unawaited(player.setSpeed(hundredths / 100));
      }
      await pumpEventQueue();
      expect(player.sentSpeeds, [0.99]);
      expect(player.pendingCount, 1);
      player.finishCurrent();
      await pumpEventQueue();
      expect(player.sentSpeeds, [0.99, 0.5]);
      player.finishCurrent();
      await pumpEventQueue();
      expect(player.pendingCount, 0);
      expect(player.state.value.speed, 0.5);
    });

    test(
      'returning to the first value while one is in flight counts',
      () async {
        unawaited(player.setSpeed(0.8));
        unawaited(player.setSpeed(1.0));
        player.finishCurrent();
        await pumpEventQueue();
        expect(player.sentSpeeds, [0.8, 1.0]);
      },
    );

    test('setSpeed completes once the last value is delivered', () async {
      unawaited(player.setSpeed(0.8));
      var completed = false;
      unawaited(player.setSpeed(0.7).then((_) => completed = true));
      player.finishCurrent();
      await pumpEventQueue();
      expect(completed, isFalse);
      player.finishCurrent();
      await pumpEventQueue();
      expect(completed, isTrue);
    });

    test('a failed change does not block later ones', () async {
      unawaited(player.setSpeed(0.8));
      player.failCurrent();
      await pumpEventQueue();
      unawaited(player.setSpeed(0.7));
      expect(player.sentSpeeds, [0.8, 0.7]);
    });

    test('nothing is sent after dispose', () async {
      unawaited(player.setSpeed(0.8));
      unawaited(player.setSpeed(0.7));
      await player.dispose();
      player.finishCurrent();
      await pumpEventQueue();
      expect(player.sentSpeeds, [0.8]);
    });
  });
}
