import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'playhead_motion.dart';
import 'timeline_geometry.dart';

typedef TimelineScrollerFactory = TimelineScroller Function(
  TickerProvider vsync,
);

abstract class TimelineScroller {
  TimelineScroller(TickerProvider vsync) {
    _controller = AnimationController(vsync: vsync)
      ..addListener(_onTransitionFrame);
    _motionTicker = vsync.createTicker(_onMotionFrame);
  }

  static const _minFlingSpeed = 200.0;

  final playhead = ValueNotifier(Duration.zero);
  final isAttached = ValueNotifier(true);

  late final AnimationController _controller;
  late final Ticker _motionTicker;
  final _motion = PlayheadMotion();
  Curve _curve = Curves.linear;
  ValueChanged<double>? _onProgress;
  VoidCallback? _onTransitionEnd;
  Duration _reported = Duration.zero;
  Duration? _unseenReport;
  bool _isPlaying = false;
  bool _isHeld = false;

  bool animationsEnabled = true;

  ValueListenable<TimelineView> get view;

  void resize(Duration duration, Size size);
  void returnToPlayhead();
  void showWholeSong();
  void zoomIn();
  void prepareZoom();
  void startGesture();
  void pan(Offset from, Offset to);
  void zoom(double factor, Offset from, Offset to);
  void glideAfterFling(Offset velocity);

  @protected
  bool get smoothsPlayhead;
  @protected
  void onPlayheadMoved();
  @protected
  void onReleased();

  @protected
  bool get isPlaying => _isPlaying;
  @protected
  bool get isHeld => _isHeld;
  @protected
  bool get isInMotion => _motionTicker.isActive;
  @protected
  bool get isInTransition => _onProgress != null;

  @mustCallSuper
  void dispose() {
    _controller.dispose();
    _motionTicker.dispose();
    playhead.dispose();
    isAttached.dispose();
  }

  void setPlaying(bool isPlaying) {
    if (isPlaying == _isPlaying) return;
    _isPlaying = isPlaying;
    if (isPlaying) returnToPlayhead();
  }

  void reportPosition(Duration position) {
    _reported = position;
    if (smoothsPlayhead) {
      _unseenReport = position;
      _startMotion();
      return;
    }
    playhead.value = position;
    onPlayheadMoved();
  }

  void hold() {
    _isHeld = true;
    cancelTransition();
  }

  void release() {
    _isHeld = false;
    onReleased();
  }

  void fling(Offset velocity) {
    if (isAttached.value || velocity.distance < _minFlingSpeed) return;
    glideAfterFling(velocity);
  }

  @protected
  void animate(
    ValueChanged<double> onProgress, {
    required Duration duration,
    required Curve curve,
    VoidCallback? onEnd,
  }) {
    cancelTransition();
    _onProgress = onProgress;
    _onTransitionEnd = onEnd;
    _curve = curve;
    if (animationsEnabled) {
      _controller
        ..duration = duration
        ..forward(from: 0);
    } else {
      onProgress(1);
      _endTransition();
    }
  }

  @protected
  void cancelTransition() {
    _controller.stop();
    _onProgress = null;
    _onTransitionEnd = null;
  }

  void _onTransitionFrame() {
    final onProgress = _onProgress;
    if (onProgress == null) return;
    onProgress(_curve.transform(_controller.value));
    if (_controller.isCompleted) _endTransition();
  }

  void _endTransition() {
    final onEnd = _onTransitionEnd;
    _onProgress = null;
    _onTransitionEnd = null;
    onEnd?.call();
  }

  void _startMotion() {
    if (_motionTicker.isActive) return;
    _motion.restartAt(playhead.value);
    _motionTicker.start();
  }

  @protected
  void stopMotion() {
    _motionTicker.stop();
    _unseenReport = null;
    playhead.value = _reported;
  }

  void _onMotionFrame(Duration elapsed) {
    if (!smoothsPlayhead) {
      stopMotion();
      return;
    }
    playhead.value = _motion.advance(
      elapsed,
      reported: _unseenReport,
      isPlaying: _isPlaying,
    );
    _unseenReport = null;
    onPlayheadMoved();
    if (_motion.isSettled) _motionTicker.stop();
  }
}
