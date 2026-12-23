import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/player/youtube_page.dart';
import 'package:loopr/player/youtube_player.dart';

class FakeBridge implements YouTubeBridge {
  FakeBridge({required this.onMessage, required this.onConnectionFailed});

  final void Function(String) onMessage;
  final VoidCallback onConnectionFailed;
  final scripts = <String>[];
  String? html;
  String? baseUrl;

  void send(Map<String, Object?> message) => onMessage(jsonEncode(message));

  void sendReady() => send({
    'type': 'ready',
    'duration': 60.5,
    'rates': [0.25, 0.5, 1, 2],
  });

  @override
  Future<void> loadPage(String html, {required String baseUrl}) async {
    this.html = html;
    this.baseUrl = baseUrl;
  }

  @override
  Future<void> runScript(String script) async => scripts.add(script);
  @override
  Widget buildView() => const SizedBox.expand();
  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const videoId = 'dQw4w9WgXcQ';
  late FakeBridge bridge;
  late YouTubePlayer player;

  YouTubePlayer create(String id) => YouTubePlayer(
    YouTubeSource(id),
    createBridge: ({required onMessage, required onConnectionFailed}) =>
        bridge = FakeBridge(
          onMessage: onMessage,
          onConnectionFailed: onConnectionFailed,
        ),
  );

  setUp(() => player = create(videoId));
  tearDown(() => player.dispose());

  test('loads the page with an https origin', () async {
    await player.load();
    expect(bridge.baseUrl, startsWith('https://'));
    expect(bridge.html, contains('"videoId":"$videoId"'));
    expect(bridge.html, isNot(contains('__CONFIG__')));
  });

  test('page data cannot close the script element', () {
    expect(buildYouTubePage('</script><b>'), isNot(contains('</script><b>')));
  });

  test('rejects an invalid video id without loading a page', () async {
    final invalid = create("');alert(1)//");
    await invalid.load();
    expect(invalid.state.value.error, PlayerErrorKind.notFound);
    expect(bridge.html, isNull);
    await invalid.dispose();
  });

  test(
    'takes duration and speeds from the player and flushes commands',
    () async {
      await player.load();
      await player.setSpeed(0.6);
      await player.seek(const Duration(milliseconds: 1500));
      await player.play();
      bridge.sendReady();
      await pumpEventQueue();
      expect(player.state.value.duration, const Duration(milliseconds: 60500));
      expect(player.state.value.availableSpeeds, [0.25, 0.5, 1.0, 2.0]);
      expect(bridge.scripts, [
        'loopr.setRate(0.5);',
        'loopr.seek(1.5,true);',
        'loopr.play();',
      ]);
    },
  );

  test('status messages update state and position', () async {
    await player.load();
    bridge.sendReady();
    await player.play();
    bridge.send({'type': 'status', 'state': 1, 'time': 2.25, 'duration': 61});
    expect(player.state.value.status, PlayerStatus.playing);
    expect(player.state.value.duration, const Duration(seconds: 61));
    expect(player.position.value, const Duration(milliseconds: 2250));
    bridge.send({'type': 'status', 'state': 3, 'time': 2.25, 'duration': 61});
    expect(player.state.value.status, PlayerStatus.buffering);
    bridge.send({'type': 'status', 'state': 0, 'time': null, 'duration': 61});
    expect(player.state.value.status, PlayerStatus.ended);
  });

  for (final (code, kind) in [
    (2, PlayerErrorKind.notFound),
    (100, PlayerErrorKind.notFound),
    (101, PlayerErrorKind.embeddingBlocked),
    (150, PlayerErrorKind.embeddingBlocked),
    (153, PlayerErrorKind.unknown),
  ]) {
    test('error $code becomes $kind', () async {
      await player.load();
      bridge.send({'type': 'error', 'code': code});
      expect(player.state.value.error, kind);
    });
  }

  test('connection failure before ready is offline', () async {
    await player.load();
    bridge.onConnectionFailed();
    expect(player.state.value.error, PlayerErrorKind.offline);
  });

  test('connection failure after ready is left to the player', () async {
    await player.load();
    bridge.sendReady();
    bridge.onConnectionFailed();
    expect(player.state.value.error, isNull);
  });

  test('malformed messages are ignored', () async {
    await player.load();
    for (final message in ['', '[]', '{}', '{"type":"status","state":"x"}']) {
      bridge.onMessage(message);
    }
    expect(player.state.value.status, PlayerStatus.loading);
  });
}
