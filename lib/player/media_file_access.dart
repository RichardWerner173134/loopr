import 'package:flutter/services.dart';

import 'player_port.dart';

const mediaChannel = MethodChannel('app.loopr/media');

class MediaAccessException implements Exception {
  const MediaAccessException(this.kind);
  final PlayerErrorKind kind;
}

Future<int> openMediaFileDescriptor(String uri) async {
  try {
    final descriptor = await mediaChannel.invokeMethod<int>(
      'openFileDescriptor',
      {'uri': uri},
    );
    if (descriptor == null) {
      throw const MediaAccessException(PlayerErrorKind.unknown);
    }
    return descriptor;
  } on PlatformException catch (error) {
    throw MediaAccessException(switch (error.code) {
      'accessLost' => PlayerErrorKind.accessLost,
      'notFound' => PlayerErrorKind.notFound,
      _ => PlayerErrorKind.unknown,
    });
  }
}

Future<void> closeMediaFileDescriptor(int descriptor) => mediaChannel
    .invokeMethod('closeFileDescriptor', {'descriptor': descriptor});
