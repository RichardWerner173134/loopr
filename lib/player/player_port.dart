import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../domain/models.dart';

enum PlayerStatus { loading, ready, playing, paused, buffering, ended, error }

enum PlayerErrorKind {
  notFound,
  accessLost,
  embeddingBlocked,
  offline,
  unknown,
}

@immutable
class PlayerSnapshot {
  const PlayerSnapshot({
    this.status = PlayerStatus.loading,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.availableSpeeds = const [1.0],
    this.error,
  });

  final PlayerStatus status;

  final Duration duration;
  final double speed;

  final List<double> availableSpeeds;

  final PlayerErrorKind? error;
}

abstract interface class PlayerPort {
  ValueListenable<PlayerSnapshot> get state;

  ValueListenable<Duration> get position;

  Future<void> load();
  Future<void> play();
  Future<void> pause();

  Future<void> seek(Duration position);

  Future<void> setSpeed(double speed);

  Widget? buildView(BuildContext context);

  Future<void> dispose();
}

typedef PlayerFactory = PlayerPort Function(MediaSource source);

class PickedMedia {
  const PickedMedia({required this.source, required this.displayName});
  final LocalSource source;
  final String displayName;
}

abstract interface class MediaImport {
  Future<PickedMedia?> pickFile();

  Stream<String> get sharedText;
}
