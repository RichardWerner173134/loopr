import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'playhead_motion.dart';
import 'sheet_viewport.dart';
import 'timeline_geometry.dart';

typedef OffscreenPlayhead = ({OffscreenSide side, int seconds});

class SheetScroller {
  SheetScroller(TickerProvider vsync) {
    _controller = AnimationController(vsync: vsync)..addListener(_onGlideFrame);
    _motionTicker = vsync.createTicker(_onMotionFrame);
    for (final source in [_sheet, playhead, isAttached]) {
      source.addListener(_locatePlayhead);
    }
  }

  static const _focusDuration = Duration(milliseconds: 280);
  static const _flingDuration = Duration(milliseconds: 600);
  static const _flingReach = 0.3;
  static const _minFlingSpeed = 200.0;

  final playhead = ValueNotifier(Duration.zero);
  final isAttached = ValueNotifier(true);
  final offscreenPlayhead = ValueNotifier<OffscreenPlayhead?>(null);
  final _sheet = ValueNotifier(SheetViewport.initial(Duration.zero, 0, 0));

  late final AnimationController _controller;
  late final Ticker _motionTicker;
  final _motion = PlayheadMotion();
  SheetViewport? _glideStart;
  SheetViewport? _glideGoal;
  Curve _glideCurve = Curves.linear;
  bool _isFlinging = false;
  Duration? _unseenReport;
  SheetViewport? _gestureStart;
  Duration? _zoomAnchor;
  bool _isPlaying = false;
  bool _isHeld = false;

  bool animationsEnabled = true;

  ValueListenable<SheetViewport> get view => _sheet;

  SheetViewport get _view => _sheet.value;
  Duration get _playheadTime => clampTime(playhead.value, _view.duration);

  void dispose() {
    _controller.dispose();
    _motionTicker.dispose();
    playhead.dispose();
    isAttached.dispose();
    offscreenPlayhead.dispose();
    _sheet.dispose();
  }

  void _locatePlayhead() {
    final side = isAttached.value ? null : _view.offscreenSideOf(_playheadTime);
    offscreenPlayhead.value = side == null
        ? null
        : (side: side, seconds: _playheadTime.inSeconds);
  }

  void resize(Duration duration, Size size, {required double chordSeconds}) {
    final focus = clampTime(playhead.value, duration);
    final adapted = _view.adaptedTo(
      duration,
      size.width,
      size.height,
      focus: focus,
      chordSeconds: chordSeconds,
    );
    if (adapted == _view) return;
    _stopGliding();
    _sheet.value = isAttached.value ? adapted.following(focus) : adapted;
  }

  void setPlaying(bool isPlaying) {
    if (isPlaying == _isPlaying) return;
    _isPlaying = isPlaying;
    if (isPlaying) returnToPlayhead();
  }

  void reportPosition(Duration position) {
    if (_isPlaying || _motionTicker.isActive) {
      _unseenReport = position;
      _startMotion();
      return;
    }
    playhead.value = position;
    _focusPlayhead();
  }

  void returnToPlayhead() {
    isAttached.value = true;
    _isFlinging = false;
    _focusPlayhead();
  }

  void showWholeSong() {
    _stopGliding();
    _sheet.value = _view.whole(focus: _playheadTime);
  }

  void zoomIn() {
    _stopGliding();
    if (_view.isWhole) isAttached.value = true;
    _sheet.value = _view.zoomedIn(
      around: isAttached.value
          ? _playheadTime
          : _view.rowNear(_view.height / 2).viewport.span.from,
      focus: _playheadTime,
    );
    _focusPlayhead();
  }

  void hold() {
    _isHeld = true;
    _stopGliding();
  }

  void release() {
    _isHeld = false;
    _zoomAnchor = null;
    _focusPlayhead();
  }

  void startGesture() => _gestureStart = _view;

  void pan(Offset from, Offset to) {
    if (_zoomAnchor != null) return;
    final next = _view.scrolledTo(_gestureStart!.scrollY + from.dy - to.dy);
    if (next == _view) return;
    isAttached.value = false;
    _sheet.value = next;
  }

  void zoom(double factor, Offset from) {
    final start = _gestureStart!;
    final anchor = _zoomAnchor ??= _isPlaying && isAttached.value
        ? _playheadTime
        : start.rowNear(from.dy).viewport.xToTime(from.dx);
    _sheet.value = start.zoomed(factor, around: anchor, focus: _playheadTime);
  }

  void fling(Offset velocity) {
    if (isAttached.value || velocity.distance < _minFlingSpeed) return;
    _glideTo(
      _view.scrolledTo(_view.scrollY - velocity.dy * _flingReach),
      duration: _flingDuration,
      curve: Curves.decelerate,
    );
    _isFlinging = _glideGoal != null;
  }

  void _focusPlayhead() {
    if (_isHeld || _isFlinging) return;
    final settled = _glideGoal ?? _view;
    final goal = isAttached.value
        ? settled.following(_playheadTime)
        : settled.focusedKeepingCentre(_playheadTime);
    _glideTo(goal, duration: _focusDuration, curve: Curves.easeInOutCubic);
  }

  void _glideTo(
    SheetViewport goal, {
    required Duration duration,
    required Curve curve,
  }) {
    if (goal == (_glideGoal ?? _view)) return;
    _stopGliding();
    if (!animationsEnabled) {
      _sheet.value = goal;
      return;
    }
    _glideStart = _view;
    _glideGoal = goal;
    _glideCurve = curve;
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  void _stopGliding() {
    _controller.stop();
    _glideStart = null;
    _glideGoal = null;
    _isFlinging = false;
  }

  void _onGlideFrame() {
    final start = _glideStart;
    final goal = _glideGoal;
    if (start == null || goal == null) return;
    final progress = _glideCurve.transform(_controller.value);
    _sheet.value = SheetViewport.lerp(start, goal, progress);
    if (!_controller.isCompleted) return;
    _stopGliding();
    _focusPlayhead();
  }

  void _startMotion() {
    if (_motionTicker.isActive) return;
    _motion.restartAt(playhead.value);
    _motionTicker.start();
  }

  void _onMotionFrame(Duration elapsed) {
    playhead.value = _motion.advance(
      elapsed,
      reported: _unseenReport,
      isPlaying: _isPlaying,
    );
    _unseenReport = null;
    _focusPlayhead();
    if (_motion.isSettled) _motionTicker.stop();
  }
}
