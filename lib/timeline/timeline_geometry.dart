import 'dart:math' as math;
import 'dart:ui' show Offset, Radius, Rect;

import '../domain/models.dart';
import 'marker_flags.dart';

const minLoopLength = Duration(milliseconds: 200);
const minTouchTarget = 48.0;

class TimelineRow {
  const TimelineRow({required this.top, required this.viewport});

  final double top;
  final TimelineViewport viewport;

  double get height => viewport.height;
}

typedef TimeSpan = ({Duration from, Duration to});

class TimelineViewport {
  const TimelineViewport({
    required this.span,
    required this.duration,
    required this.width,
    required this.height,
    required this.pixelsPerMicrosecond,
  });

  static const inset = 24.0;

  final TimeSpan span;
  final Duration duration;
  final double width;
  final double height;
  final double pixelsPerMicrosecond;

  double timeToX(Duration time) =>
      inset + (time - span.from).inMicroseconds * pixelsPerMicrosecond;

  Duration xToTime(double x) {
    final microseconds =
        span.from.inMicroseconds + (x - inset) / pixelsPerMicrosecond;
    final time = Duration(milliseconds: (microseconds / 1000).round());
    return time < span.from ? span.from : clampTime(time, span.to);
  }

  bool beginsHere(Duration time) =>
      time >= span.from && (time < span.to || time >= duration);

  bool endsHere(Duration time) =>
      time <= span.to && (time > span.from || time <= Duration.zero);

  bool overlaps(Duration from, Duration to) =>
      from < to && from < span.to && to > span.from;

  double leftOf(Duration from) => from < span.from ? 0 : timeToX(from);

  double rightOf(Duration to) => to > span.to ? width : timeToX(to);
}

Duration clampTime(Duration time, Duration max) {
  if (time < Duration.zero) return Duration.zero;
  return time > max ? max : time;
}

LoopRegion moveLoopEdge(
  LoopRegion loop,
  Duration to,
  Duration duration, {
  required bool isStart,
}) {
  if (isStart) {
    final latestStart = clampTime(loop.end - minLoopLength, duration);
    return loop.copyWith(start: clampTime(to, latestStart));
  }
  final earliestEnd = loop.start + minLoopLength;
  return loop.copyWith(
    end: clampTime(to < earliestEnd ? earliestEnd : to, duration),
  );
}

bool isSameMarker(Marker a, Marker b) =>
    a.id == null ? identical(a, b) : a.id == b.id;

bool isSameChord(ChordEvent a, ChordEvent b) =>
    a.id == null ? identical(a, b) : a.id == b.id;

LoopRegion? resolveBoundLoop(LoopRegion? loop, List<Marker> markers) {
  if (loop == null) return null;
  Duration edge(int? markerId, Duration fallback) {
    if (markerId == null) return fallback;
    for (final marker in markers) {
      if (marker.id == markerId) return marker.position;
    }
    return fallback;
  }

  final start = edge(loop.startMarkerId, loop.start);
  final end = edge(loop.endMarkerId, loop.end);
  if (start <= end) return loop.copyWith(start: start, end: end);
  return loop.copyWith(
    start: end,
    end: start,
    startMarkerId: () => loop.endMarkerId,
    endMarkerId: () => loop.startMarkerId,
  );
}

class TimelineLayout {
  const TimelineLayout(this.height);

  static const flagHeight = 20.0;
  static const braceThickness = 6.0;
  static const handleWidth = 12.0;
  static const handleHeight = 20.0;
  static const trackRadius = Radius.circular(4);
  static const _smallHeight = 112.0;
  static const _largeHeight = 420.0;
  static const _laneGap = 1.0;
  static const _flagGap = 3.0;
  static const _minTrackHeight = 14.0;
  static const _heightForSecondFlagLevel = 28.0;

  final double height;

  double _scaled(double small, double large) {
    final growth = (height - _smallHeight) / (_largeHeight - _smallHeight);
    return small + (large - small) * growth.clamp(0.0, 1.0);
  }

  double get chordLaneHeight =>
      math.min(height * 0.43, _scaled(minTouchTarget, 100));
  double get textScale => _scaled(1, 1.5);
  double get rulerHeight => _scaled(14, 21);
  double get tickHeight => _scaled(4, 10);
  double get playheadKnob => _scaled(7.3, 9.3);

  double get trackBottom => height - rulerHeight - tickHeight - 1;
  double get _braceTopWithOneLevel =>
      chordLaneHeight + _laneGap + flagHeight + _flagGap;
  double get _spareHeight =>
      trackBottom - _braceTopWithOneLevel - braceThickness - _minTrackHeight;

  int get flagLevels => _spareHeight >= _heightForSecondFlagLevel ? 2 : 1;

  double get braceTop =>
      _braceTopWithOneLevel + (flagLevels - 1) * (flagHeight + _flagGap);
  double get trackTop => braceTop + braceThickness;
  double get handleY => braceTop + handleHeight / 2;
  double get markerFlagY => flagY(0);

  double flagY(int level) =>
      braceTop - flagHeight / 2 - _flagGap - level * (flagHeight + _flagGap);

  Rect trackRect(TimelineViewport viewport) => Rect.fromLTRB(
    viewport.timeToX(viewport.span.from),
    trackTop,
    viewport.timeToX(viewport.span.to),
    math.max(trackTop + 1, trackBottom),
  );

  Rect handleRect(double edgeX, {required bool isStart}) => Rect.fromLTWH(
    isStart ? edgeX - handleWidth : edgeX,
    braceTop,
    handleWidth,
    handleHeight,
  );
}

sealed class TimelineTarget {
  const TimelineTarget();
  Duration get position;
}

final class MarkerTarget extends TimelineTarget {
  const MarkerTarget(this.marker);
  final Marker marker;
  @override
  Duration get position => marker.position;
}

final class ChordTarget extends TimelineTarget {
  const ChordTarget(this.chord);
  final ChordEvent chord;
  @override
  Duration get position => chord.position;
}

final class LoopHandleTarget extends TimelineTarget {
  const LoopHandleTarget(this.loop, {required this.isStart});
  final LoopRegion loop;
  final bool isStart;
  @override
  Duration get position => isStart ? loop.start : loop.end;
}

class TimelineScene {
  TimelineScene({
    required this.viewport,
    required List<Marker> markers,
    required List<ChordEvent> chords,
    this.loop,
    this.measureLabel = estimateLabelWidth,
  }) : markers = [...markers]..sort((a, b) => a.position.compareTo(b.position)),
       chords = [...chords]..sort((a, b) => a.position.compareTo(b.position));

  TimelineScene._sorted(
    this.viewport,
    this.markers,
    this.chords,
    this.loop,
    this.measureLabel,
  );

  TimelineScene withViewport(TimelineViewport viewport) =>
      TimelineScene._sorted(viewport, markers, chords, loop, measureLabel);

  static const minDraggableChordGap = 24.0;
  static const _chipReachLeft = 12.0;

  final TimelineViewport viewport;
  late final layout = TimelineLayout(viewport.height);
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? loop;
  final LabelMeasure measureLabel;

  double chordX(int i) => viewport.timeToX(chords[i].position);
  double _gapAfterChord(int i) =>
      i + 1 < chords.length ? chordX(i + 1) - chordX(i) : double.infinity;
  double get _maxChipWidth => 64 * layout.textScale;

  double chordChipWidth(int i) =>
      math.min(_maxChipWidth, _gapAfterChord(i) - 2);

  late final List<MarkerFlag> flags = MarkerFlagArranger(
    viewport: viewport,
    layout: layout,
    measure: measureLabel,
  ).arrange(markers);

  bool isBoundToLoop(Marker marker) =>
      marker.id != null &&
      (marker.id == loop?.startMarkerId || marker.id == loop?.endMarkerId);

  bool showsLoopEdge({required bool isStart}) {
    final loop = this.loop;
    if (loop == null) return false;
    return isStart
        ? viewport.beginsHere(loop.start)
        : viewport.endsHere(loop.end);
  }

  Offset? anchorOfMarker(Marker marker) {
    for (final flag in flags) {
      if (isSameMarker(marker, flag.marker)) return Offset(flag.x, flag.top);
    }
    return null;
  }

  Offset? anchorOfHandle({required bool isStart}) =>
      showsLoopEdge(isStart: isStart)
      ? Offset(
          viewport.timeToX(isStart ? loop!.start : loop!.end),
          layout.braceTop,
        )
      : null;

  TimelineTarget? hit(double x, double y) {
    if (y >= layout.chordLaneHeight) return _hitTrack(x, y);
    final i = _chordIndexAt(x);
    return i == null ? null : ChordTarget(chords[i]);
  }

  TimelineTarget? hitForDrag(double x, double y) {
    if (y >= layout.chordLaneHeight) return _hitTrack(x, y);
    final i = _chordIndexAt(x);
    return i == null || _isCrowded(i) ? null : ChordTarget(chords[i]);
  }

  bool _isCrowded(int i) =>
      _gapAfterChord(i) < minDraggableChordGap ||
      (i > 0 && _gapAfterChord(i - 1) < minDraggableChordGap);

  int? _chordIndexAt(double x) {
    bool isHere(int i) => viewport.beginsHere(chords[i].position);
    final last = chords.lastIndexWhere(
      (c) => viewport.timeToX(c.position) <= x,
    );
    if (last >= 0 && x < chordX(last) + _maxChipWidth && isHere(last)) {
      return last;
    }
    final next = last + 1;
    final isJustBeforeNext =
        next < chords.length &&
        chordX(next) - x <= _chipReachLeft &&
        isHere(next);
    return isJustBeforeNext ? next : null;
  }

  TimelineTarget? _hitTrack(double x, double y) {
    TimelineTarget? nearest;
    var nearestDistance = double.infinity;
    for (final (target, distance) in [
      ..._loopHandlesNear(x, y),
      ..._markersNear(x, y),
    ]) {
      if (distance < nearestDistance) {
        nearest = target;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  static double _squaredDistance(double x, double y, Rect shape) {
    double outside(double value, double from, double to) =>
        math.max(0, math.max(from - value, value - to));
    final dx = outside(x, shape.left, shape.right);
    final dy = outside(y, shape.top, shape.bottom);
    return dx * dx + dy * dy;
  }

  Rect _touchArea(Offset center) {
    final area = Rect.fromCenter(
      center: center,
      width: minTouchTarget,
      height: minTouchTarget,
    );
    final hidden = math.max(0.0, layout.chordLaneHeight - area.top);
    return area.shift(Offset(0, hidden));
  }

  Rect flagTouchArea(MarkerFlag flag) =>
      _touchArea(Offset(flag.x, flag.centerY));

  Rect handleTouchArea(Duration time, {required bool isStart}) => _touchArea(
    layout.handleRect(viewport.timeToX(time), isStart: isStart).center,
  );

  Iterable<(TimelineTarget, double)> _loopHandlesNear(
    double x,
    double y,
  ) sync* {
    final loop = this.loop;
    if (loop == null) return;
    for (final isStart in const [true, false]) {
      if (!showsLoopEdge(isStart: isStart)) continue;
      final edge = isStart ? loop.start : loop.end;
      if (!_touches(handleTouchArea(edge, isStart: isStart), x, y)) continue;
      yield (
        LoopHandleTarget(loop, isStart: isStart),
        _squaredDistance(
          x,
          y,
          layout.handleRect(viewport.timeToX(edge), isStart: isStart),
        ),
      );
    }
  }

  Iterable<(TimelineTarget, double)> _markersNear(double x, double y) sync* {
    for (final flag in flags) {
      final isTouched =
          _touches(flagTouchArea(flag), x, y) || _touches(flag.rect, x, y);
      if (!isTouched) continue;
      yield (MarkerTarget(flag.marker), _squaredDistance(x, y, flag.rect));
    }
  }

  static bool _touches(Rect area, double x, double y) =>
      x >= area.left && x <= area.right && y >= area.top && y <= area.bottom;

  bool hasSameContentAs(TimelineScene other) =>
      layout.height == other.layout.height &&
      loop?.start == other.loop?.start &&
      loop?.end == other.loop?.end &&
      loop?.startMarkerId == other.loop?.startMarkerId &&
      loop?.endMarkerId == other.loop?.endMarkerId &&
      _hasIdenticalItems(markers, other.markers) &&
      _hasIdenticalItems(chords, other.chords);

  static bool _hasIdenticalItems(List<Object> a, List<Object> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }
}

const _rulerStepsInMilliseconds = [
  ...[100, 200, 500, 1000, 2000, 5000, 10000, 15000, 30000],
  ...[60000, 120000, 300000, 600000, 1800000],
];

Duration rulerStep(double pixelsPerMicrosecond, {double minGap = 64}) {
  for (final milliseconds in _rulerStepsInMilliseconds) {
    if (milliseconds * 1000 * pixelsPerMicrosecond >= minGap) {
      return Duration(milliseconds: milliseconds);
    }
  }
  final hours = minGap / pixelsPerMicrosecond / Duration.microsecondsPerHour;
  return Duration(hours: math.max(1, hours.ceil()));
}

String formatTime(Duration time) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final minutes = time.inMinutes.remainder(60);
  final seconds = twoDigits(time.inSeconds.remainder(60));
  return time.inHours > 0
      ? '${time.inHours}:${twoDigits(minutes)}:$seconds'
      : '$minutes:$seconds';
}
