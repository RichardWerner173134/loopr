import 'dart:math' as math;

import '../domain/models.dart';

const minLoopLength = Duration(milliseconds: 200);
const minTouchTarget = 48.0;

class TimelineViewport {
  const TimelineViewport._(
    this.duration,
    this.width,
    this.pixelsPerMicrosecond,
    this.startMicroseconds,
  );

  factory TimelineViewport.whole(Duration duration, double width) =>
      TimelineViewport._(duration, width, _wholeScale(duration, width), 0);

  static const inset = 24.0;
  static const maxPixelsPerMicrosecond = 500 / Duration.microsecondsPerSecond;

  final Duration duration;
  final double width;
  final double pixelsPerMicrosecond;
  final double startMicroseconds;

  static double _wholeScale(Duration duration, double width) =>
      math.max(1.0, width - 2 * inset) / math.max(1, duration.inMicroseconds);

  double get _minScale => _wholeScale(duration, width);
  double get _maxScale => math.max(maxPixelsPerMicrosecond, _minScale);

  bool get isWhole => pixelsPerMicrosecond <= _minScale * 1.0001;
  bool get canZoomIn => pixelsPerMicrosecond < _maxScale * 0.999;

  double get centerX => width / 2;

  double clampScale(double scale) =>
      scale.clamp(_minScale, _maxScale).toDouble();

  TimelineViewport _clamped(double scale, double start) {
    final clampedScale = clampScale(scale);
    final fromStartToCenter = (centerX - inset) / clampedScale;
    return TimelineViewport._(
      duration,
      width,
      clampedScale,
      start
          .clamp(
            -fromStartToCenter,
            duration.inMicroseconds - fromStartToCenter,
          )
          .toDouble(),
    );
  }

  double _microsecondsAt(double x) =>
      startMicroseconds + (x - inset) / pixelsPerMicrosecond;

  double timeToX(Duration time) =>
      inset + (time.inMicroseconds - startMicroseconds) * pixelsPerMicrosecond;

  Duration xToTime(double x) => clampTime(
    Duration(milliseconds: (_microsecondsAt(x) / 1000).round()),
    duration,
  );

  TimelineViewport transformed({
    double factor = 1,
    required double fromX,
    required double toX,
  }) {
    final scale = clampScale(pixelsPerMicrosecond * factor);
    return _clamped(scale, _microsecondsAt(fromX) - (toX - inset) / scale);
  }

  TimelineViewport placing(Duration time, {required double x, double? scale}) {
    final newScale = clampScale(scale ?? pixelsPerMicrosecond);
    return _clamped(newScale, time.inMicroseconds - (x - inset) / newScale);
  }

  TimelineViewport adaptedTo(Duration newDuration, double newWidth) {
    if (newDuration == duration && newWidth == width) return this;
    final whole = TimelineViewport.whole(newDuration, newWidth);
    if (isWhole) return whole;
    return whole.placing(
      Duration(microseconds: _microsecondsAt(centerX).round()),
      x: whole.centerX,
      scale: pixelsPerMicrosecond,
    );
  }

  bool shows(Duration time) {
    final x = timeToX(time);
    return x >= inset / 2 && x <= width - inset / 2;
  }

  static TimelineViewport lerp(
    TimelineViewport a,
    TimelineViewport b,
    double t,
  ) {
    if (t >= 1) return b;
    double mix(double from, double to) => from + (to - from) * t;
    return b._clamped(
      mix(a.pixelsPerMicrosecond, b.pixelsPerMicrosecond),
      mix(a.startMicroseconds, b.startMicroseconds),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TimelineViewport &&
      other.duration == duration &&
      other.width == width &&
      other.pixelsPerMicrosecond == pixelsPerMicrosecond &&
      other.startMicroseconds == startMicroseconds;
  @override
  int get hashCode =>
      Object.hash(duration, width, pixelsPerMicrosecond, startMicroseconds);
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

class TimelineLayout {
  const TimelineLayout(this.height);

  final double height;

  double get chordLaneHeight =>
      math.min(height, (height * 0.4).clamp(minTouchTarget, 56.0).toDouble());
  double get trackTop => chordLaneHeight;
  double get markerFlagY => trackTop + 12;
  double get barY => math.max(trackTop + 12, height - 26);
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
    required this.layout,
    required List<Marker> markers,
    required List<ChordEvent> chords,
    this.loop,
  }) : markers = [...markers]..sort((a, b) => a.position.compareTo(b.position)),
       chords = [...chords]..sort((a, b) => a.position.compareTo(b.position));

  TimelineScene._sorted(
    this.viewport,
    this.layout,
    this.markers,
    this.chords,
    this.loop,
  );

  TimelineScene withViewport(TimelineViewport viewport) =>
      TimelineScene._sorted(viewport, layout, markers, chords, loop);

  static const gripOffset = 11.0;
  static const minDraggableChordGap = 24.0;
  static const _maxChipWidth = 64.0;
  static const _chipReachLeft = 12.0;
  static const _maxMarkerLabelWidth = 84.0;
  static const _markerLabelReachDown = 14.0;

  final TimelineViewport viewport;
  final TimelineLayout layout;
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? loop;

  double chordX(int i) => viewport.timeToX(chords[i].position);
  double markerX(int i) => viewport.timeToX(markers[i].position);

  double _gapAfterChord(int i) =>
      i + 1 < chords.length ? chordX(i + 1) - chordX(i) : double.infinity;
  double _gapAfterMarker(int i) =>
      i + 1 < markers.length ? markerX(i + 1) - markerX(i) : double.infinity;

  double chordChipWidth(int i) =>
      math.min(_maxChipWidth, _gapAfterChord(i) - 2);
  double markerLabelWidth(int i) =>
      math.min(_maxMarkerLabelWidth, _gapAfterMarker(i) - 2);

  double gripX(LoopRegion loop, {required bool isStart}) => isStart
      ? viewport.timeToX(loop.start) - gripOffset
      : viewport.timeToX(loop.end) + gripOffset;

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
    final last = chords.lastIndexWhere(
      (c) => viewport.timeToX(c.position) <= x,
    );
    if (last >= 0 && x < chordX(last) + _maxChipWidth) return last;
    final next = last + 1;
    final isJustBeforeNext =
        next < chords.length && chordX(next) - x <= _chipReachLeft;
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

  Iterable<(TimelineTarget, double)> _loopHandlesNear(
    double x,
    double y,
  ) sync* {
    final loop = this.loop;
    if (loop == null) return;
    for (final isStart in const [true, false]) {
      final dx = (x - gripX(loop, isStart: isStart)).abs();
      final dy = (y - layout.barY).abs();
      if (math.max(dx, dy) <= minTouchTarget / 2) {
        yield (LoopHandleTarget(loop, isStart: isStart), dx * dx + dy * dy);
      }
    }
  }

  Iterable<(TimelineTarget, double)> _markersNear(double x, double y) sync* {
    if (y > layout.trackTop + minTouchTarget) return;
    const reach = minTouchTarget / 2;
    final dy = y - layout.markerFlagY;
    for (var i = 0; i < markers.length; i++) {
      final dx = x - markerX(i);
      final isOnFlag = dx.abs() <= reach;
      final isOnName =
          (markers[i].name ?? '').isNotEmpty &&
          dx > 0 &&
          dx <= markerLabelWidth(i) &&
          dy <= _markerLabelReachDown;
      if (!isOnFlag && !isOnName) continue;
      final distanceX = math.min(dx.abs(), reach);
      yield (MarkerTarget(markers[i]), distanceX * distanceX + dy * dy);
    }
  }

  bool hasSameContentAs(TimelineScene other) =>
      layout.height == other.layout.height &&
      loop?.start == other.loop?.start &&
      loop?.end == other.loop?.end &&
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
