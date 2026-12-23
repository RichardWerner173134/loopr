import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'playhead_motion.dart';
import 'timeline_geometry.dart';

sealed class _Transition {
  const _Transition();
}

final class _Glide extends _Transition {
  const _Glide(this.from, this.to);
  final TimelineViewport from;
  final TimelineViewport to;
}

final class _PlayheadApproach extends _Transition {
  const _PlayheadApproach({required this.fromX, this.scales});
  final double fromX;
  final ({double from, double to})? scales;
}

class TimelineScroller {
  TimelineScroller(TickerProvider vsync) {
    _controller = AnimationController(vsync: vsync)
      ..addListener(_onTransitionFrame);
    _motionTicker = vsync.createTicker(_onMotionFrame);
  }

  static const _transitionDuration = Duration(milliseconds: 250);
  static const _flingDuration = Duration(milliseconds: 500);
  static const _flingReach = 0.25;
  static const _minFlingSpeed = 200.0;
  static const _zoomStep = 3.0;

  final viewport = ValueNotifier(TimelineViewport.whole(Duration.zero, 0));
  final playhead = ValueNotifier(Duration.zero);
  final isAttached = ValueNotifier(true);

  late final AnimationController _controller;
  late final Ticker _motionTicker;
  final _motion = PlayheadMotion();
  Curve _curve = Curves.easeInOut;
  _Transition? _transition;
  Duration _reported = Duration.zero;
  Duration? _unseenReport;
  TimelineViewport? _gestureStart;
  bool _isPlaying = false;
  bool _isHeld = false;
  bool _isZoomingAtPlayhead = false;

  bool animationsEnabled = true;

  TimelineViewport get _view => viewport.value;

  bool get _tracksPlayhead =>
      isAttached.value &&
      !_view.isWhole &&
      (_isPlaying || _motionTicker.isActive);

  void dispose() {
    _controller.dispose();
    _motionTicker.dispose();
    viewport.dispose();
    playhead.dispose();
    isAttached.dispose();
  }

  void resize(Duration duration, double width) {
    final adapted = _view.adaptedTo(duration, width);
    if (adapted == _view) return;
    _cancelTransition();
    viewport.value = adapted;
    if (_tracksPlayhead) _placePlayhead();
  }

  void reportPosition(Duration position) {
    _reported = position;
    if (_tracksPlayhead) {
      _unseenReport = position;
      _startMotion();
      return;
    }
    playhead.value = position;
    if (!_isPlaying) _revealPausedPlayhead();
  }

  void setPlaying(bool isPlaying) {
    if (isPlaying == _isPlaying) return;
    _isPlaying = isPlaying;
    if (isPlaying) returnToPlayhead();
  }

  void returnToPlayhead() {
    isAttached.value = true;
    if (!_view.isWhole && !_isHeld) _approachPlayhead();
  }

  void showWholeSong() =>
      _glideTo(TimelineViewport.whole(_view.duration, _view.width));

  void zoomIn() {
    if (_view.isWhole) isAttached.value = true;
    if (isAttached.value) {
      _approachPlayhead(zoomFactor: _zoomStep);
    } else {
      final center = _view.centerX;
      _glideTo(
        _view.transformed(factor: _zoomStep, fromX: center, toX: center),
      );
    }
  }

  void hold() {
    _isHeld = true;
    _cancelTransition();
  }

  void prepareZoom() {
    if (!_isZoomingAtPlayhead && _tracksPlayhead) _startZoomAtPlayhead();
  }

  void release() {
    _isHeld = false;
    _isZoomingAtPlayhead = false;
    if (_view.isWhole) {
      final whole = TimelineViewport.whole(_view.duration, _view.width);
      if (_view != whole) _glideTo(whole);
    } else if (_tracksPlayhead) {
      _approachPlayhead();
    }
  }

  void startGesture() => _gestureStart = _view;

  void pan({required double fromX, required double toX}) {
    if (_view.isWhole || _isZoomingAtPlayhead) return;
    final next = _gestureStart!.transformed(fromX: fromX, toX: toX);
    if (next == _view) return;
    isAttached.value = false;
    _stopMotion();
    viewport.value = next;
  }

  void zoom(double factor, {required double fromX, required double toX}) {
    if (_isPlaying && isAttached.value) {
      _zoomAtPlayhead(factor);
    } else {
      viewport.value = _gestureStart!.transformed(
        factor: factor,
        fromX: fromX,
        toX: toX,
      );
    }
  }

  void fling(double speed) {
    if (_view.isWhole || isAttached.value || speed.abs() < _minFlingSpeed) {
      return;
    }
    _glideTo(
      _view.transformed(fromX: 0, toX: speed * _flingReach),
      duration: _flingDuration,
      curve: Curves.decelerate,
    );
  }

  void _zoomAtPlayhead(double factor) {
    final start = _gestureStart!;
    if (start.isWhole && factor <= 1 && !_isZoomingAtPlayhead) return;
    if (!_isZoomingAtPlayhead) _startZoomAtPlayhead();
    _placePlayhead(scale: start.pixelsPerMicrosecond * factor);
  }

  void _startZoomAtPlayhead() {
    _isZoomingAtPlayhead = true;
    _approachPlayhead();
  }

  void _revealPausedPlayhead() {
    if (_isHeld || !isAttached.value || _view.isWhole) return;
    if (!_view.shows(playhead.value)) _approachPlayhead();
  }

  void _glideTo(
    TimelineViewport target, {
    Duration duration = _transitionDuration,
    Curve curve = Curves.easeInOut,
  }) => _run(_Glide(_view, target), duration, curve);

  void _approachPlayhead({double? zoomFactor}) {
    final scale = _view.pixelsPerMicrosecond;
    _run(
      _PlayheadApproach(
        fromX: _view
            .timeToX(playhead.value)
            .clamp(-_view.width, 2 * _view.width)
            .toDouble(),
        scales: zoomFactor == null
            ? null
            : (from: scale, to: _view.clampScale(scale * zoomFactor)),
      ),
      _transitionDuration,
      Curves.easeInOut,
    );
  }

  void _run(_Transition transition, Duration duration, Curve curve) {
    _cancelTransition();
    _transition = transition;
    _curve = curve;
    if (animationsEnabled) {
      _controller
        ..duration = duration
        ..forward(from: 0);
    } else {
      _controller.value = 1;
      _finishTransition();
    }
  }

  void _cancelTransition() {
    _controller.stop();
    _transition = null;
  }

  void _onTransitionFrame() {
    switch (_transition) {
      case _Glide(:final from, :final to):
        viewport.value = TimelineViewport.lerp(from, to, _progress);
      case _PlayheadApproach():
        _placePlayhead();
      case null:
        return;
    }
    if (_controller.isCompleted) _finishTransition();
  }

  void _finishTransition() {
    final wasGlide = _transition is _Glide;
    _transition = null;
    if (wasGlide && _tracksPlayhead) _approachPlayhead();
  }

  double get _progress => _curve.transform(_controller.value);

  void _placePlayhead({double? scale}) {
    final transition = _transition;
    if (transition is _Glide || (_isHeld && !_isZoomingAtPlayhead)) return;
    final center = _view.centerX;
    final approach = transition as _PlayheadApproach?;
    final scales = approach?.scales;
    viewport.value = _view.placing(
      clampTime(playhead.value, _view.duration),
      x: approach == null
          ? center
          : lerpDouble(approach.fromX, center, _progress)!,
      scale:
          scale ??
          (scales == null
              ? null
              : lerpDouble(scales.from, scales.to, _progress)),
    );
  }

  void _startMotion() {
    if (_motionTicker.isActive) return;
    _motion.restartAt(playhead.value);
    _motionTicker.start();
  }

  void _stopMotion() {
    _motionTicker.stop();
    _unseenReport = null;
    playhead.value = _reported;
  }

  void _onMotionFrame(Duration elapsed) {
    if (!_tracksPlayhead) {
      _stopMotion();
      return;
    }
    playhead.value = _motion.advance(
      elapsed,
      reported: _unseenReport,
      isPlaying: _isPlaying,
    );
    _unseenReport = null;
    _placePlayhead();
    if (_motion.isSettled) _motionTicker.stop();
  }
}
