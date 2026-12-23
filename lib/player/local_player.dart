import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../domain/models.dart';
import 'media_file_access.dart';
import 'player_core.dart';
import 'player_port.dart';
import 'position_extrapolator.dart';

final localPlayerSpeeds = List<double>.unmodifiable([
  for (var hundredths = 25; hundredths <= 150; hundredths++) hundredths / 100,
]);

class LocalPlayer extends PlayerCore {
  LocalPlayer(this.source) : super(initialSpeeds: localPlayerSpeeds);

  static const _positionInterval = Duration(milliseconds: 40);
  static const _openTimeout = Duration(seconds: 10);
  static const _errorSettleTime = Duration(milliseconds: 1500);
  static const _descriptorReleaseDelay = Duration(seconds: 10);

  final LocalSource source;
  final _extrapolator = PositionExtrapolator();
  final _subscriptions = <StreamSubscription<Object?>>[];

  Player? _player;
  final _videoController = ValueNotifier<VideoController?>(null);
  AppLifecycleListener? _lifecycle;
  Timer? _positionTimer;
  Timer? _openTimer;
  int? _descriptor;
  bool _reachedEnd = false;
  bool _waitingForData = false;

  @override
  Future<void> open() async {
    final String playableUri;
    try {
      playableUri = await _resolvePlayableUri();
    } on MediaAccessException catch (error) {
      fail(error.kind);
      return;
    }
    if (isDisposed) {
      _closeDescriptorAfter(Duration.zero);
      return;
    }
    MediaKit.ensureInitialized();
    final player = _player = Player();
    if (source.hasVideo) {
      _videoController.value = VideoController(player);
      _lifecycle = AppLifecycleListener(onHide: pause);
    }
    _listenTo(player);
    await _configure(player.platform! as NativePlayer);
    if (isDisposed) return;
    _failUnlessReadyWithin(_openTimeout);
    await player.open(Media(playableUri), play: false);
  }

  Future<String> _resolvePlayableUri() async {
    final uri = Uri.parse(source.uri);
    if (uri.isScheme('content')) {
      final descriptor = await openMediaFileDescriptor(source.uri);
      _descriptor = descriptor;
      return 'fd://$descriptor';
    }
    final path = uri.isScheme('file') ? uri.toFilePath() : source.uri;
    if (!await File(path).exists()) {
      throw const MediaAccessException(PlayerErrorKind.notFound);
    }
    return path;
  }

  void _listenTo(Player player) {
    _subscriptions.addAll([
      player.stream.duration.listen(_onDuration),
      player.stream.position.listen(_onEnginePosition),
      player.stream.error.listen(
        (_) => _failUnlessReadyWithin(_errorSettleTime),
      ),
    ]);
  }

  Future<void> _configure(NativePlayer engine) async {
    await engine.setProperty('keep-open-pause', 'no');
    await engine.setProperty('hr-seek-framedrop', 'yes');
    await engine.observeProperty('eof-reached', _onEndReached);
    await engine.observeProperty('paused-for-cache', _onWaitingForData);
  }

  void _failUnlessReadyWithin(Duration limit) {
    if (isReady || isDisposed) return;
    _openTimer?.cancel();
    _openTimer = Timer(limit, _resolveMissingDuration);
  }

  void _resolveMissingDuration() {
    final player = _player;
    if (isReady || isDisposed || player == null) return;
    final hasAudio = player.state.tracks.audio.any(
      (track) => track.id != 'auto' && track.id != 'no',
    );
    if (hasAudio) {
      unawaited(markReady(duration: Duration.zero));
    } else {
      fail(PlayerErrorKind.unknown);
    }
  }

  void _onDuration(Duration duration) {
    if (duration <= Duration.zero || isDisposed) return;
    _openTimer?.cancel();
    if (isReady) {
      reportDuration(duration);
    } else {
      unawaited(markReady(duration: duration));
    }
  }

  void _onEnginePosition(Duration position) {
    if (isDisposed || !isReady) return;
    _extrapolator.report(position);
    reportPosition(position);
  }

  void _reportEstimatedPosition() {
    if (state.value.status != PlayerStatus.playing) return;
    final estimate = _extrapolator.estimate(state.value.speed);
    if (estimate != null) reportPosition(estimate);
  }

  Future<void> _onEndReached(String value) async {
    if (isDisposed) return;
    _reachedEnd = value == 'yes';
    if (_reachedEnd) {
      _extrapolator.forget();
      reportEnded();
    } else {
      _reportActivity();
    }
  }

  Future<void> _onWaitingForData(String value) async {
    if (isDisposed) return;
    _waitingForData = value == 'yes';
    _reportActivity();
  }

  void _reportActivity() {
    if (!wantsToPlay) return;
    if (_waitingForData) {
      _extrapolator.forget();
      reportBuffering();
    } else {
      reportPlaying();
    }
  }

  @override
  Future<void> performPlay() async {
    _positionTimer ??= Timer.periodic(
      _positionInterval,
      (_) => _reportEstimatedPosition(),
    );
    _extrapolator.forget();
    await _player?.play();
    _reportActivity();
  }

  @override
  Future<void> performPause() async {
    _positionTimer?.cancel();
    _positionTimer = null;
    _extrapolator.forget();
    await _player?.pause();
    if (!wantsToPlay) reportPaused();
  }

  @override
  Future<void> performSeek(
    Duration position, {
    required bool keepPlaying,
  }) async {
    final wasAtEnd = _reachedEnd;
    _extrapolator.forget();
    if (wasAtEnd && !keepPlaying) await _player?.pause();
    await _player?.seek(position);
    if (wasAtEnd && wantsToPlay) await _player?.play();
  }

  @override
  Future<void> performSetSpeed(double speed) async => _player?.setRate(speed);

  @override
  Widget? buildView(BuildContext context) {
    if (!source.hasVideo) return null;
    return ValueListenableBuilder(
      valueListenable: _videoController,
      builder: (context, controller, _) => controller == null
          ? const ColoredBox(color: Color(0xFF000000))
          : Video(
              controller: controller,
              controls: NoVideoControls,
              wakelock: false,
              pauseUponEnteringBackgroundMode: false,
            ),
    );
  }

  @override
  Future<void> release() async {
    _positionTimer?.cancel();
    _openTimer?.cancel();
    _lifecycle?.dispose();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    try {
      await _player?.dispose();
    } finally {
      _closeDescriptorAfter(_descriptorReleaseDelay);
    }
  }

  // libmpv is destroyed five seconds after dispose and may read until then.
  void _closeDescriptorAfter(Duration delay) {
    final descriptor = _descriptor;
    if (descriptor == null) return;
    _descriptor = null;
    Timer(delay, () => closeMediaFileDescriptor(descriptor).ignore());
  }
}
