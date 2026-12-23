import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'playhead_motion.dart';
import 'sheet_viewport.dart';
import 'timeline_geometry.dart';

class SheetScroller {
  SheetScroller(TickerProvider vsync) {
    _controller = AnimationController(vsync: vsync)..addListener(_onGlideFrame);
    _motionTicker = vsync.createTicker(_onMotionFrame);
  }

  static const _rowChangeDuration = Duration(milliseconds: 450);
  static const _flingDuration = Duration(milliseconds: 600);
  static const _flingReach = 0.3;
  static const _minFlingSpeed = 200.0;

  final playhead = ValueNotifier(Duration.zero);
  final isAttached = ValueNotifier(true);
  final _sheet = ValueNotifier(SheetViewport.initial(Duration.zero, 0, 0));

  late final AnimationController _controller;
  late final Ticker _motionTicker;
  final _motion = PlayheadMotion();
  ValueChanged<double>? _onGlideProgress;
  Duration? _unseenReport;
  SheetViewport? _gestureStart;
  Duration? _zoomAnchor;
  bool _isPlaying = false;
  bool _isHeld = false;

  bool animationsEnabled = true;

  ValueListenable<SheetViewport> get view => _sheet;

  SheetViewport get _view => _sheet.value;
  Duration get _playheadTime => clampTime(playhead.value, _view.duration);
  bool get _isGliding => _onGlideProgress != null;

  void dispose() {
    _controller.dispose();
    _motionTicker.dispose();
    playhead.dispose();
    isAttached.dispose();
    _sheet.dispose();
  }

  void resize(Duration duration, Size size) {
    final adapted = _view.adaptedTo(duration, size.width, size.height);
    if (adapted == _view) return;
    _stopGliding();
    _sheet.value = isAttached.value
        ? adapted.following(clampTime(playhead.value, duration))
        : adapted;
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
    _onPlayheadMoved();
  }

  void returnToPlayhead() {
    isAttached.value = true;
    _follow();
  }

  void showWholeSong() {
    _stopGliding();
    _sheet.value = _view.whole;
  }

  void zoomIn() {
    _stopGliding();
    if (_view.isWhole) isAttached.value = true;
    final around = isAttached.value
        ? _playheadTime
        : _view.visibleRows.first.viewport.span.from;
    _sheet.value = _view.zoomedIn(around: around);
    if (isAttached.value) _follow();
  }

  void hold() {
    _isHeld = true;
    _stopGliding();
  }

  void release() {
    _isHeld = false;
    _zoomAnchor = null;
    if (_isPlaying) _follow();
  }

  void startGesture() => _gestureStart = _view;

  void pan(Offset from, Offset to) {
    if (_zoomAnchor != null) return;
    final next = _gestureStart!.scrolledTo(
      _gestureStart!.scrollY + from.dy - to.dy,
    );
    if (next == _view) return;
    isAttached.value = false;
    _sheet.value = next;
  }

  void zoom(double factor, Offset from) {
    final start = _gestureStart!;
    final anchor = _zoomAnchor ??= _isPlaying && isAttached.value
        ? _playheadTime
        : start.rowNear(from.dy).viewport.xToTime(from.dx);
    _sheet.value = start.zoomed(factor, around: anchor);
  }

  void fling(Offset velocity) {
    if (isAttached.value || velocity.distance < _minFlingSpeed) return;
    _glideTo(
      _view.scrollY - velocity.dy * _flingReach,
      duration: _flingDuration,
      curve: Curves.decelerate,
    );
  }

  void _onPlayheadMoved() {
    if (_isPlaying || !_view.showsRowOf(_playheadTime)) _follow();
  }

  void _follow() {
    if (!isAttached.value || _isHeld || _isGliding) return;
    final target = _view.following(_playheadTime);
    if (target == _view) return;
    _glideTo(
      target.scrollY,
      duration: _rowChangeDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  void _glideTo(double y, {required Duration duration, required Curve curve}) {
    _stopGliding();
    final from = _view.scrollY;
    final to = _view.scrolledTo(y).scrollY;
    if (!animationsEnabled) {
      _sheet.value = _view.scrolledTo(to);
      return;
    }
    _onGlideProgress = (progress) => _sheet.value = _view.scrolledTo(
      lerpDouble(from, to, curve.transform(progress))!,
    );
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  void _stopGliding() {
    _controller.stop();
    _onGlideProgress = null;
  }

  void _onGlideFrame() {
    _onGlideProgress?.call(_controller.value);
    if (_controller.isCompleted) _onGlideProgress = null;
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
    _onPlayheadMoved();
    if (_motion.isSettled) _motionTicker.stop();
  }
}
