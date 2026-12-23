import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'sheet_viewport.dart';
import 'timeline_geometry.dart';
import 'timeline_scroller.dart';

class SheetScroller extends TimelineScroller {
  SheetScroller(super.vsync);

  static const _rowChangeDuration = Duration(milliseconds: 450);
  static const _flingDuration = Duration(milliseconds: 600);
  static const _flingReach = 0.3;

  final _sheet = ValueNotifier(SheetViewport.initial(Duration.zero, 0, 0));
  SheetViewport? _gestureStart;
  Duration? _zoomAnchor;

  @override
  ValueListenable<SheetViewport> get view => _sheet;

  SheetViewport get _view => _sheet.value;
  Duration get _playheadTime => clampTime(playhead.value, _view.duration);

  @override
  bool get smoothsPlayhead => isPlaying || isInMotion;

  @override
  void dispose() {
    super.dispose();
    _sheet.dispose();
  }

  @override
  void resize(Duration duration, Size size) {
    final adapted = _view.adaptedTo(duration, size.width, size.height);
    if (adapted == _view) return;
    cancelTransition();
    _sheet.value = isAttached.value
        ? adapted.following(clampTime(playhead.value, duration))
        : adapted;
  }

  @override
  void returnToPlayhead() {
    isAttached.value = true;
    _follow();
  }

  @override
  void showWholeSong() {
    cancelTransition();
    _sheet.value = _view.whole;
  }

  @override
  void zoomIn() {
    cancelTransition();
    if (_view.isWhole) isAttached.value = true;
    final around = isAttached.value
        ? _playheadTime
        : _view.visibleRows.first.viewport.span!.from;
    _sheet.value = _view.zoomedIn(around: around);
    if (isAttached.value) _follow();
  }

  @override
  void prepareZoom() {}

  @override
  void onReleased() {
    _zoomAnchor = null;
    if (isPlaying) _follow();
  }

  @override
  void startGesture() => _gestureStart = _view;

  @override
  void pan(Offset from, Offset to) {
    if (_zoomAnchor != null) return;
    final next = _gestureStart!.scrolledTo(
      _gestureStart!.scrollY + from.dy - to.dy,
    );
    if (next == _view) return;
    isAttached.value = false;
    _sheet.value = next;
  }

  @override
  void zoom(double factor, Offset from, Offset to) {
    final start = _gestureStart!;
    final anchor = _zoomAnchor ??= isPlaying && isAttached.value
        ? _playheadTime
        : start.rowNear(from.dy).viewport.xToTime(from.dx);
    _sheet.value = start.zoomed(factor, around: anchor);
  }

  @override
  void glideAfterFling(Offset velocity) => _glideTo(
    _view.scrollY - velocity.dy * _flingReach,
    duration: _flingDuration,
    curve: Curves.decelerate,
  );

  @override
  void onPlayheadMoved() {
    if (isPlaying) {
      _follow();
    } else if (!_view.showsRowOf(_playheadTime)) {
      _follow();
    }
  }

  void _follow() {
    if (!isAttached.value || isHeld || isInTransition) return;
    final target = _view.following(_playheadTime);
    if (target == _view) return;
    _glideTo(
      target.scrollY,
      duration: _rowChangeDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  void _glideTo(double y, {required Duration duration, required Curve curve}) {
    final from = _view.scrollY;
    final to = _view.scrolledTo(y).scrollY;
    animate(
      (progress) =>
          _sheet.value = _view.scrolledTo(lerpDouble(from, to, progress)!),
      duration: duration,
      curve: curve,
    );
  }
}
