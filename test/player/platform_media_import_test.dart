import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/local_player.dart';
import 'package:loopr/player/media_file_access.dart';
import 'package:loopr/player/platform_media_import.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/player/position_extrapolator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void answerWith(Future<Object?> Function(MethodCall call) handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(mediaChannel, handler);

  const source = LocalSource(uri: 'content://media/1', hasVideo: false);

  test('maps the picked file', () async {
    answerWith(
      (_) async => {
        'uri': 'content://media/1',
        'displayName': 'Song.mp4',
        'hasVideo': true,
      },
    );
    final picked = await PlatformMediaImport().pickFile();
    expect(
      picked!.source,
      const LocalSource(uri: 'content://media/1', hasVideo: true),
    );
    expect(picked.displayName, 'Song.mp4');
  });

  test('cancelled pick is null', () async {
    answerWith((_) async => null);
    expect(await PlatformMediaImport().pickFile(), isNull);
  });

  for (final kind in [PlayerErrorKind.accessLost, PlayerErrorKind.notFound]) {
    test('unreadable content uri becomes $kind', () async {
      answerWith((_) async => throw PlatformException(code: kind.name));
      final player = LocalPlayer(source);
      await player.load();
      expect(player.state.value.error, kind);
      await player.dispose();
    });
  }

  test('missing plain file becomes notFound', () async {
    final player = LocalPlayer(
      const LocalSource(uri: 'does-not-exist.mp3', hasVideo: false),
    );
    await player.load();
    expect(player.state.value.error, PlayerErrorKind.notFound);
    await player.dispose();
  });

  test('extrapolation follows the speed and is limited', () {
    final extrapolator = PositionExtrapolator();
    expect(extrapolator.estimate(1), isNull);
    extrapolator.report(const Duration(seconds: 1));
    expect(
      extrapolator.estimate(0.5, elapsed: const Duration(milliseconds: 100)),
      const Duration(milliseconds: 1050),
    );
    expect(
      extrapolator.estimate(1, elapsed: const Duration(seconds: 9)),
      const Duration(milliseconds: 1400),
    );
  });
}
