import 'dart:math' as math;

import '../domain/models.dart';

const minLoopLength = Duration(milliseconds: 200);
const minTouchTarget = 48.0;

abstract interface class TimelineView {
  Duration get duration;
  bool get isWhole;
  bool get canZoomIn;
  List<TimelineRow> get visibleRows;
  TimelineRow rowOf(Duration time);
  TimelineRow rowNear(double y);
  double distanceTo(TimelineView other);
}

class TimelineRow {
  const TimelineRow({required this.top, required this.viewport});

  final double top;
  final TimelineViewport viewport;

  double get height => viewport.height;
}

typedef TimeSpan = ({Duration from, Duration to});

class TimelineViewport implements TimelineView {
  const TimelineViewport._(
    this.duration,
    this.width,
    this.height,
    this.pixelsPerMicrosecond,
    this.startMicroseconds,
  ) : span = null;

  factory TimelineViewport.whole(
    Duration duration,
    double width, [
    double height = 0,
  ]) => TimelineViewport._(
    duration,
    width,
    height,
    _wholeScale(duration, width),
    0,
  );

  TimelineViewport.ofSpan(
    TimeSpan this.span, {
    required this.duration,
    required this.width,
    required this.height,
    required this.pixelsPerMicrosecond,
  }) : startMicroseconds = span.from.inMicroseconds.toDouble();

  static const inset = 24.0;
  static const maxPixelsPerMicrosecond = 500 / Duration.microsecondsPerSecond;

  @override
  final Duration duration;
  final double width;
  final double height;
  final double pixelsPerMicrosecond;
  final double startMicroseconds;
  final TimeSpan? span;

  static double _wholeScale(Duration duration, double width) =>
      math.max(1.0, width - 2 * inset) / math.max(1, duration.inMicroseconds);

  double get _minScale => _wholeScale(duration, width);
  double get _maxScale => math.max(maxPixelsPerMicrosecond, _minScale);

  @override
  bool get isWhole => pixelsPerMicrosecond <= _minScale * 1.0001;
  @override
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
      height,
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

  Duration xToTime(double x) {
    final time = Duration(milliseconds: (_microsecondsAt(x) / 1000).round());
    final span = this.span;
    if (span != null && time < span.from) return span.from;
    return clampTime(time, span?.to ?? duration);
  }

  bool beginsHere(Duration time) {
    final span = this.span;
    if (span == null) return true;
    return time >= span.from && (time < span.to || time >= duration);
  }

  bool endsHere(Duration time) {
    final span = this.span;
    if (span == null) return true;
    return time <= span.to && (time > span.from || time <= Duration.zero);
  }

  double leftOf(Duration from) =>
      span != null && from < span!.from ? 0 : timeToX(from);

  double rightOf(Duration to) =>
      span != null && to > span!.to ? width : timeToX(to);

  @override
  List<TimelineRow> get visibleRows => [TimelineRow(top: 0, viewport: this)];

  @override
  TimelineRow rowOf(Duration time) => visibleRows.single;

  @override
  TimelineRow rowNear(double y) => visibleRows.single;

  @override
  double distanceTo(TimelineView other) {
    if (other is! TimelineViewport ||
        other.pixelsPerMicrosecond != pixelsPerMicrosecond) {
      return double.infinity;
    }
    final moved = startMicroseconds - other.startMicroseconds;
    return (moved * pixelsPerMicrosecond).abs();
  }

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

  TimelineViewport adaptedTo(
    Duration newDuration,
    double newWidth, [
    double newHeight = 0,
  ]) {
    final isUnchanged =
        newDuration == duration && newWidth == width && newHeight == height;
    if (isUnchanged) return this;
    final whole = TimelineViewport.whole(newDuration, newWidth, newHeight);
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
      other.height == height &&
      other.span == span &&
      other.pixelsPerMicrosecond == pixelsPerMicrosecond &&
      other.startMicroseconds == startMicroseconds;
  @override
  int get hashCode => Object.hash(
    duration,
    width,
    height,
    pixelsPerMicrosecond,
    startMicroseconds,
    span,
  );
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

  static const _smallHeight = 112.0;
  static const _largeHeight = 420.0;
  static const _maxFlagLevels = 3;
  static const _flagGap = 3.0;

  final double height;

  double _scaled(double small, double large) {
    final growth = (height - _smallHeight) / (_largeHeight - _smallHeight);
    return small + (large - small) * growth.clamp(0.0, 1.0);
  }

  double get chordLaneHeight =>
      math.min(height * 0.43, _scaled(minTouchTarget, 100));
  double get trackTop => chordLaneHeight;
  double get textScale => _scaled(1, 1.5);
  double get rulerHeight => _scaled(14, 21);
  double get flagHeight => _scaled(22, 42);
  double get gripWidth => _scaled(22, 28);
  double get gripHeight => _scaled(32, 68);
  double get barThickness => _scaled(8, 14);

  double get barY =>
      math.max(trackTop + 12, height - rulerHeight - gripHeight / 2 - 1);
  double get markerFlagY => flagY(0);

  double flagY(int level) =>
      trackTop + 2 + flagHeight / 2 + level * (flagHeight + _flagGap);

  int get flagLevels {
    final room = barY - gripHeight / 2 - trackTop;
    return (room / (flagHeight + _flagGap)).floor().clamp(1, _maxFlagLevels);
  }
}

class MarkerFlag {
  MarkerFlag({
    required this.marker,
    required this.x,
    required this.centerY,
    required this.width,
  });

  final Marker marker;
  final double x;
  final double centerY;
  double width;

  double get right => x + width;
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
      TimelineScene._sorted(
        viewport,
        viewport.height == 0 ? layout : TimelineLayout(viewport.height),
        markers,
        chords,
        loop,
      );

  static const minDraggableChordGap = 24.0;
  static const _chipReachLeft = 12.0;
  static const _flagPadding = 8.0;
  static const _letterWidth = 7.6;
  static const _maxFlagLetters = 14;

  final TimelineViewport viewport;
  final TimelineLayout layout;
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? loop;

  double chordX(int i) => viewport.timeToX(chords[i].position);
  double _gapAfterChord(int i) =>
      i + 1 < chords.length ? chordX(i + 1) - chordX(i) : double.infinity;
  double get _maxChipWidth => 64 * layout.textScale;

  double chordChipWidth(int i) =>
      math.min(_maxChipWidth, _gapAfterChord(i) - 2);

  double get _emptyFlagWidth => layout.flagHeight * 0.8;

  double _wantedFlagWidth(Marker marker) {
    final letters = math.min((marker.name ?? '').length, _maxFlagLetters);
    if (letters == 0) return _emptyFlagWidth;
    return letters * _letterWidth * layout.textScale + 2 * _flagPadding;
  }

  late final List<MarkerFlag> flags = _arrangeFlags();

  List<MarkerFlag> _arrangeFlags() {
    final lastInLevel = List<MarkerFlag?>.filled(layout.flagLevels, null);
    final flags = <MarkerFlag>[];
    for (final marker in markers) {
      if (!viewport.beginsHere(marker.position)) continue;
      final x = viewport.timeToX(marker.position);
      final level = _freestLevel(lastInLevel, x);
      final previous = lastInLevel[level];
      if (previous != null && previous.right > x - 2) {
        previous.width = math.max(3, x - 2 - previous.x);
      }
      final flag = MarkerFlag(
        marker: marker,
        x: x,
        centerY: layout.flagY(level),
        width: _wantedFlagWidth(marker),
      );
      lastInLevel[level] = flag;
      flags.add(flag);
    }
    return flags;
  }

  static int _freestLevel(List<MarkerFlag?> lastInLevel, double x) {
    var freest = 0;
    var earliestRight = double.infinity;
    for (final (level, flag) in lastInLevel.indexed) {
      final right = flag?.right ?? double.negativeInfinity;
      if (right <= x - 2) return level;
      if (right < earliestRight) {
        freest = level;
        earliestRight = right;
      }
    }
    return freest;
  }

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

  double gripXAt(Duration time, {required bool isStart}) =>
      viewport.timeToX(time) + (isStart ? -1 : 1) * layout.gripWidth / 2;

  double gripX(LoopRegion loop, {required bool isStart}) =>
      gripXAt(isStart ? loop.start : loop.end, isStart: isStart);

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

  static double _outside(double distance, double halfSize) =>
      math.max(0, distance.abs() - halfSize);

  Iterable<(TimelineTarget, double)> _loopHandlesNear(
    double x,
    double y,
  ) sync* {
    final loop = this.loop;
    if (loop == null) return;
    const reach = minTouchTarget / 2;
    for (final isStart in const [true, false]) {
      if (!showsLoopEdge(isStart: isStart)) continue;
      final dx = x - gripX(loop, isStart: isStart);
      final dy = y - layout.barY;
      if (dx.abs() > reach ||
          dy.abs() > math.max(reach, layout.gripHeight / 2)) {
        continue;
      }
      final outsideX = _outside(dx, layout.gripWidth / 2);
      final outsideY = _outside(dy, layout.gripHeight / 2);
      yield (
        LoopHandleTarget(loop, isStart: isStart),
        outsideX * outsideX + outsideY * outsideY,
      );
    }
  }

  Iterable<(TimelineTarget, double)> _markersNear(double x, double y) sync* {
    const reach = minTouchTarget / 2;
    for (final flag in flags) {
      final dy = y - flag.centerY;
      final isInReach =
          x >= flag.x - reach &&
          x <= flag.x + math.max(reach, flag.width) &&
          dy.abs() <= reach;
      if (!isInReach) continue;
      final outsideX = _outside(x - flag.x - flag.width / 2, flag.width / 2);
      final outsideY = _outside(dy, layout.flagHeight / 2);
      yield (
        MarkerTarget(flag.marker),
        outsideX * outsideX + outsideY * outsideY,
      );
    }
  }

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
