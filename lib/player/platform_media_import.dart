import 'package:flutter/services.dart';

import '../domain/models.dart';
import 'media_file_access.dart';
import 'player_port.dart';

class PlatformMediaImport implements MediaImport {
  static const _sharedTextChannel = EventChannel('app.loopr/shared_text');

  static final Stream<String> _sharedText = _sharedTextChannel
      .receiveBroadcastStream()
      .cast<String>();

  @override
  Future<PickedMedia?> pickFile() async {
    final picked = await mediaChannel.invokeMapMethod<String, Object?>(
      'pickFile',
    );
    if (picked == null) return null;
    return PickedMedia(
      source: LocalSource(
        uri: picked['uri']! as String,
        hasVideo: picked['hasVideo']! as bool,
      ),
      displayName: picked['displayName']! as String,
    );
  }

  @override
  Stream<String> get sharedText => _sharedText;
}
