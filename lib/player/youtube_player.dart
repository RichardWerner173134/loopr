import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../domain/models.dart';
import 'player_core.dart';
import 'player_port.dart';
import 'youtube_page.dart';
import 'youtube_url.dart';
import 'youtube_web_view.dart';

abstract interface class YouTubeBridge {
  Future<void> loadPage(String html, {required String baseUrl});
  Future<void> runScript(String script);
  Widget buildView();
  Future<void> close();
}

typedef YouTubeBridgeFactory = YouTubeBridge Function({
  required void Function(String message) onMessage,
  required VoidCallback onConnectionFailed,
});

PlayerErrorKind youTubeErrorKind(int? code) => switch (code) {
  2 || 100 => PlayerErrorKind.notFound,
  101 || 150 => PlayerErrorKind.embeddingBlocked,
  _ => PlayerErrorKind.unknown,
};

class YouTubePlayer extends PlayerCore {
  YouTubePlayer(
    this.source, {
    YouTubeBridgeFactory createBridge = YouTubeWebView.new,
    super.clock,
    super.screenWake,
  }) {
    _bridge = createBridge(
      onMessage: handleMessage,
      onConnectionFailed: _failIfNotReady,
    );
  }

  static const _loadTimeout = Duration(seconds: 20);
  static const _minimumViewSize = 200.0;

  final YouTubeSource source;
  late final YouTubeBridge _bridge;
  AppLifecycleListener? _lifecycle;
  Timer? _loadTimer;

  @override
  Future<void> open() async {
    if (!isValidYouTubeVideoId(source.videoId)) {
      fail(PlayerErrorKind.notFound);
      return;
    }
    _lifecycle = AppLifecycleListener(onHide: pause);
    _loadTimer = Timer(_loadTimeout, _failIfNotReady);
    await _bridge.loadPage(
      buildYouTubePage(source.videoId),
      baseUrl: youTubePageOrigin,
    );
  }

  void _failIfNotReady() {
    if (!isReady) fail(PlayerErrorKind.offline);
  }

  @visibleForTesting
  void handleMessage(String message) {
    if (isDisposed) return;
    final Object? content;
    try {
      content = jsonDecode(message);
    } on FormatException {
      return;
    }
    if (content is! Map<String, Object?>) return;
    switch (content['type']) {
      case 'ready':
        _loadTimer?.cancel();
        unawaited(
          markReady(
            duration: _duration(content['duration']) ?? Duration.zero,
            speeds: _speeds(content['rates']),
          ),
        );
      case 'rates':
        reportAvailableSpeeds(_speeds(content['rates']));
      case 'status':
        _handleStatus(content);
      case 'error':
        final code = content['code'];
        fail(youTubeErrorKind(code is num ? code.toInt() : null));
      case 'offline':
        _failIfNotReady();
    }
  }

  void _handleStatus(Map<String, Object?> content) {
    final duration = _duration(content['duration']);
    if (duration != null) reportDuration(duration);
    final time = _duration(content['time']);
    if (time != null) reportPosition(time);
    switch (content['state']) {
      case 0:
        reportEnded();
      case 1:
        reportPlaying();
      case -1 || 3:
        reportBuffering();
      case 2 || 5:
        reportPaused();
    }
  }

  Duration? _duration(Object? seconds) {
    if (seconds is! num || !seconds.isFinite || seconds < 0) return null;
    return Duration(milliseconds: (seconds * 1000).round());
  }

  List<double> _speeds(Object? rates) {
    final speeds = [
      if (rates is List)
        for (final rate in rates)
          if (rate is num && rate.isFinite && rate > 0) rate.toDouble(),
    ]..sort();
    return speeds.isEmpty ? const [1.0] : speeds;
  }

  Future<void> _call(String function, [List<Object> arguments = const []]) =>
      _bridge.runScript(
        'loopr.$function(${arguments.map(jsonEncode).join(',')});',
      );

  @override
  Future<void> performPlay() => _call('play');

  @override
  Future<void> performPause() => _call('pause');

  @override
  Future<void> performSeek(Duration position, {required bool keepPlaying}) =>
      _call('seek', [position.inMilliseconds / 1000, keepPlaying]);

  @override
  Future<void> performSetSpeed(double speed) => _call('setRate', [speed]);

  @override
  Widget? buildView(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minWidth: _minimumViewSize,
      minHeight: _minimumViewSize,
    ),
    child: _bridge.buildView(),
  );

  @override
  Future<void> release() async {
    _loadTimer?.cancel();
    _lifecycle?.dispose();
    await _bridge.close();
  }
}
