import 'dart:math' as math;

import '../domain/models.dart';

const minLoopLength = Duration(milliseconds: 200);
const minTouchTarget = 48.0;

class TimelineRow {
  const TimelineRow({
    required this.index,
    required this.top,
    required this.viewport,
  });

  final int index;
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
    required this.focusHeight,
    this.emphasis = 0,
    this.isDense = false,
    required this.pixelsPerMicrosecond,
  });

  static const leftInset = 52.0;
  static const rightInset = 15.0;
  static const insets = leftInset + rightInset;
  static const _overhang = 6.0;

  final TimeSpan span;
  final Duration duration;
  final double width;
  final double height;
  final double focusHeight;
  final double emphasis;
  final bool isDense;
  final double pixelsPerMicrosecond;

  double get left => leftInset;
  double get right => timeToX(span.to);

  double timeToX(Duration time) =>
      leftInset + (time - span.from).inMicroseconds * pixelsPerMicrosecond;

  Duration xToTime(double x) {
    final microseconds =
        span.from.inMicroseconds + (x - leftInset) / pixelsPerMicrosecond;
    final time = Duration(milliseconds: (microseconds / 1000).round());
    return time < span.from ? span.from : clampTime(time, span.to);
  }

  bool beginsHere(Duration time) =>
      time >= span.from && (time < span.to || time >= duration);

  bool endsHere(Duration time) =>
      time <= span.to && (time > span.from || time <= Duration.zero);

  bool overlaps(Duration from, Duration to) =>
      from < to && from < span.to && to > span.from;

  double leftOf(Duration from) =>
      from < span.from ? left - _overhang : timeToX(from);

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
