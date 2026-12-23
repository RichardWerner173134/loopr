import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'timeline_geometry.dart';
import 'timeline_scroller.dart';

class RowScroller extends TimelineScroller {
  RowScroller(super.vsync);

  static const _transitionDuration = Duration(milliseconds: 250);
  static const _flingDuration = Duration(milliseconds: 500);
  static const _flingReach = 0.25;
  static const _zoomStep = 3.0;

  final _viewport = ValueNotifier(TimelineViewport.whole(Duration.zero, 0));
  TimelineViewport? _gestureStart;
  double? _approachX;
  bool _isGliding = false;
  bool _isZoomingAtPlayhead = false;

  @override
  ValueListenable<TimelineViewport> get view => _viewport;

  TimelineViewport get _view => _viewport.value;
  TimelineViewport get _whole =>
      TimelineViewport.whole(_view.duration, _view.width, _view.height);

  @override
  bool get smoothsPlayhead =>
      isAttached.value && !_view.isWhole && (isPlaying || isInMotion);

  @override
  void dispose() {
    super.dispose();
    _viewport.dispose();
  }

  @override
  void cancelTransition() {
    super.cancelTransition();
    _isGliding = false;
    _approachX = null;
  }

  @override
  void resize(Duration duration, Size size) {
    final adapted = _view.adaptedTo(duration, size.width, size.height);
    if (adapted == _view) return;
    cancelTransition();
    _viewport.value = adapted;
    if (smoothsPlayhead) _placePlayhead();
  }

  @override
  void returnToPlayhead() {
    isAttached.value = true;
    if (!_view.isWhole && !isHeld) _approachPlayhead();
  }

  @override
  void showWholeSong() => _glideTo(_whole);

  @override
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

  @override
  void prepareZoom() {
    if (!_isZoomingAtPlayhead && smoothsPlayhead) _startZoomAtPlayhead();
  }

  @override
  void onReleased() {
    _isZoomingAtPlayhead = false;
    if (_view.isWhole) {
      if (_view != _whole) _glideTo(_whole);
    } else if (smoothsPlayhead) {
      _approachPlayhead();
    }
  }

  @override
  void startGesture() => _gestureStart = _view;

  @override
  void pan(Offset from, Offset to) {
    if (_view.isWhole || _isZoomingAtPlayhead) return;
    final next = _gestureStart!.transformed(fromX: from.dx, toX: to.dx);
    if (next == _view) return;
    isAttached.value = false;
    stopMotion();
    _viewport.value = next;
  }

  @override
  void zoom(double factor, Offset from, Offset to) {
    if (isPlaying && isAttached.value) {
      _zoomAtPlayhead(factor);
    } else {
      _viewport.value = _gestureStart!.transformed(
        factor: factor,
        fromX: from.dx,
        toX: to.dx,
      );
    }
  }

  @override
  void glideAfterFling(Offset velocity) {
    if (_view.isWhole) return;
    _glideTo(
      _view.transformed(fromX: 0, toX: velocity.dx * _flingReach),
      duration: _flingDuration,
      curve: Curves.decelerate,
    );
  }

  @override
  void onPlayheadMoved() {
    if (smoothsPlayhead) {
      _placePlayhead();
    } else if (!isPlaying) {
      _revealPausedPlayhead();
    }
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
    if (isHeld || !isAttached.value || _view.isWhole) return;
    if (!_view.shows(playhead.value)) _approachPlayhead();
  }

  void _glideTo(
    TimelineViewport target, {
    Duration duration = _transitionDuration,
    Curve curve = Curves.easeInOut,
  }) {
    final from = _view;
    animate(
      (progress) =>
          _viewport.value = TimelineViewport.lerp(from, target, progress),
      duration: duration,
      curve: curve,
      onEnd: () {
        _isGliding = false;
        if (smoothsPlayhead) _approachPlayhead();
      },
    );
    _isGliding = isInTransition;
  }

  void _approachPlayhead({double? zoomFactor}) {
    final fromX = _view
        .timeToX(playhead.value)
        .clamp(-_view.width, 2 * _view.width)
        .toDouble();
    final fromScale = _view.pixelsPerMicrosecond;
    final toScale = zoomFactor == null
        ? null
        : _view.clampScale(fromScale * zoomFactor);
    animate(
      (progress) {
        _approachX = lerpDouble(fromX, _view.centerX, progress);
        _placePlayhead(
          scale: lerpDouble(
            toScale == null ? null : fromScale,
            toScale,
            progress,
          ),
        );
      },
      duration: _transitionDuration,
      curve: Curves.easeInOut,
      onEnd: () => _approachX = null,
    );
  }

  void _placePlayhead({double? scale}) {
    if (_isGliding || (isHeld && !_isZoomingAtPlayhead)) return;
    _viewport.value = _view.placing(
      clampTime(playhead.value, _view.duration),
      x: _approachX ?? _view.centerX,
      scale: scale,
    );
  }
}
