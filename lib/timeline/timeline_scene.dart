import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../domain/models.dart';
import 'row_layout.dart';
import 'row_signs.dart';
import 'timeline_geometry.dart';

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
  static const _chordReachRight = 64.0;
  static const _chordReachLeft = 12.0;

  final TimelineViewport viewport;
  late final layout = RowLayout(viewport);
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? loop;
  final LabelMeasure measureLabel;

  double chordX(int i) => viewport.timeToX(chords[i].position);
  double _gapAfterChord(int i) =>
      i + 1 < chords.length ? chordX(i + 1) - chordX(i) : double.infinity;

  late final List<RowSign> signs = RowSignArranger(
    viewport: viewport,
    layout: layout,
    measure: measureLabel,
  ).arrange(markers, loop: loop);

  TimelineTarget? hit(Offset at) {
    final isAboveLine = at.dy < layout.lineTop;
    return isAboveLine
        ? _chordAt(at) ?? _signAt(at)
        : _signAt(at) ?? _chordAt(at);
  }

  TimelineTarget? hitForDrag(Offset at) {
    final target = hit(at);
    return target is ChordTarget && _isCrowded(target.chord) ? null : target;
  }

  TimelineTarget? hitForLongPress(Offset at) => switch (hit(at)) {
    LoopHandleTarget(:final loop, :final isStart) => _boundMarker(
      isStart ? loop.startMarkerId : loop.endMarkerId,
    ),
    final target => target,
  };

  MarkerTarget? _boundMarker(int? id) {
    for (final marker in markers) {
      if (id != null && marker.id == id) return MarkerTarget(marker);
    }
    return null;
  }

  bool _isCrowded(ChordEvent chord) {
    final i = chords.indexOf(chord);
    return _gapAfterChord(i) < minDraggableChordGap ||
        (i > 0 && _gapAfterChord(i - 1) < minDraggableChordGap);
  }

  ChordTarget? _chordAt(Offset at) {
    if (at.dy < layout.chordTouchTop || at.dy > layout.chordTouchBottom) {
      return null;
    }
    bool isHere(int i) => viewport.beginsHere(chords[i].position);
    final last = chords.lastIndexWhere(
      (chord) => viewport.timeToX(chord.position) <= at.dx,
    );
    if (last >= 0 && at.dx < chordX(last) + _chordReachRight && isHere(last)) {
      return ChordTarget(chords[last]);
    }
    final next = last + 1;
    final isJustBeforeNext =
        next < chords.length &&
        chordX(next) - at.dx <= _chordReachLeft &&
        isHere(next);
    return isJustBeforeNext ? ChordTarget(chords[next]) : null;
  }

  TimelineTarget? _signAt(Offset at) {
    RowSign? nearest;
    for (final sign in signs) {
      if (!signTouchArea(sign).contains(at)) continue;
      if (nearest == null || _isPreferred(sign, nearest, at.dx)) nearest = sign;
    }
    return nearest?.target;
  }

  static bool _isPreferred(RowSign sign, RowSign rival, double x) {
    final advantage = rival.distanceTo(x) - sign.distanceTo(x);
    return advantage > 0 || (advantage == 0 && sign.isHandle);
  }

  Rect signTouchArea(RowSign sign) {
    final missing = math.max(0.0, minTouchTarget - sign.symbol.width) / 2;
    return Rect.fromLTRB(
      math.min(sign.left, sign.symbol.left - missing),
      layout.signTouchTop,
      math.max(sign.right, sign.symbol.right + missing),
      layout.height,
    );
  }

  Rect chordTouchArea(int i) => Rect.fromLTRB(
    chordX(i),
    layout.chordTouchTop,
    chordX(i) + minTouchTarget,
    layout.chordTouchBottom,
  );

  bool hasSameContentAs(TimelineScene other) =>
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
