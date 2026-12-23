import 'dart:math' as math;
import 'dart:ui' show Rect;

import '../domain/models.dart';
import 'bookmark_shape.dart';
import 'row_layout.dart';
import 'timeline_geometry.dart';

typedef LabelMeasure = double Function(String label, {required bool isHandle});

double estimateLabelWidth(String label, {required bool isHandle}) =>
    label.length * 9.0;

class RowSign {
  const RowSign({
    required this.target,
    required this.marker,
    required this.label,
    required this.x,
    required this.symbol,
    required this.labelLeft,
    required this.labelWidth,
  });

  final TimelineTarget target;
  final Marker? marker;
  final String label;
  final double x;
  final Rect symbol;
  final double labelLeft;
  final double labelWidth;

  bool get isHandle => target is LoopHandleTarget;
  double get left =>
      label.isEmpty ? symbol.left : math.min(symbol.left, labelLeft);
  double get right => label.isEmpty
      ? symbol.right
      : math.max(symbol.right, labelLeft + labelWidth);

  double distanceTo(double x) => math.max(0, math.max(left - x, x - right));
}

typedef _Candidate = ({
  TimelineTarget target,
  Marker? marker,
  double x,
  Rect symbol,
  String title,
  String shortTitle,
});

class RowSignArranger {
  RowSignArranger({
    required this.viewport,
    required this.layout,
    required this.measure,
  });

  static const _gap = 6.0;
  static const _maxLabelWidth = 140.0;
  static const _minCutNameWidth = 32.0;

  final TimelineViewport viewport;
  final RowLayout layout;
  final LabelMeasure measure;
  late double _freeUntil = viewport.width - _gap / 2;

  List<RowSign> arrange(List<Marker> sortedMarkers, {LoopRegion? loop}) {
    final candidates = [
      ..._markerCandidates(sortedMarkers, loop),
      if (loop != null) ..._handleCandidates(sortedMarkers, loop),
    ]..sort((a, b) => a.symbol.left.compareTo(b.symbol.left));
    return [
      for (var i = candidates.length - 1; i >= 0; i--)
        _place(
          candidates[i],
          freeFrom: i == 0 ? 0 : candidates[i - 1].symbol.right + _gap,
        ),
    ].reversed.toList();
  }

  RowSign arrangeOpeningLoop(Duration start) {
    final opening = LoopRegion(songId: 0, start: start, end: viewport.duration);
    return _place(
      _handleCandidates(const [], opening).first,
      freeFrom: viewport.left,
    );
  }

  bool _showsEdge(LoopRegion loop, {required bool isStart}) =>
      isStart ? viewport.beginsHere(loop.start) : viewport.endsHere(loop.end);

  Iterable<_Candidate> _markerCandidates(
    List<Marker> markers,
    LoopRegion? loop,
  ) sync* {
    for (final (i, marker) in markers.indexed) {
      if (!viewport.beginsHere(marker.position)) continue;
      if (loop != null && _isShownAsHandle(marker, loop)) continue;
      final x = viewport.timeToX(marker.position);
      yield (
        target: MarkerTarget(marker),
        marker: marker,
        x: x,
        symbol: layout.markerSymbol(x, bookmarkSize),
        title: _titleOf(marker, i),
        shortTitle: '${i + 1}',
      );
    }
  }

  bool _isShownAsHandle(Marker marker, LoopRegion loop) =>
      marker.id != null &&
      (marker.id == loop.startMarkerId && _showsEdge(loop, isStart: true) ||
          marker.id == loop.endMarkerId && _showsEdge(loop, isStart: false));

  static String _titleOf(Marker marker, int index) {
    final name = (marker.name ?? '').trim();
    return name.isEmpty ? '${index + 1}' : name;
  }

  Iterable<_Candidate> _handleCandidates(
    List<Marker> markers,
    LoopRegion loop,
  ) sync* {
    for (final isStart in const [true, false]) {
      if (!_showsEdge(loop, isStart: isStart)) continue;
      final time = isStart ? loop.start : loop.end;
      final markerId = isStart ? loop.startMarkerId : loop.endMarkerId;
      final index = markerId == null
          ? -1
          : markers.indexWhere((marker) => marker.id == markerId);
      final isBound = index >= 0;
      final x = viewport.timeToX(time);
      yield (
        target: LoopHandleTarget(loop, isStart: isStart),
        marker: isBound ? markers[index] : null,
        x: x,
        symbol: layout.handleSymbol(x, isStart: isStart),
        title: isBound ? _titleOf(markers[index], index) : formatTime(time),
        shortTitle: isBound ? '${index + 1}' : '',
      );
    }
  }

  RowSign _place(_Candidate candidate, {required double freeFrom}) {
    final isHandle = candidate.target is LoopHandleTarget;
    double widthOf(String label) =>
        math.min(_maxLabelWidth, measure(label, isHandle: isHandle));
    final symbol = candidate.symbol;
    final right = symbol.right + _gap;
    final room = _freeUntil - right;
    final titleWidth = widthOf(candidate.title);
    final shortWidth = widthOf(candidate.shortTitle);
    final leftOfSymbol = symbol.left - _gap - titleWidth;
    final canHangLeft = leftOfSymbol >= math.max(viewport.left, freeFrom);
    final (label, left, width) = switch (room) {
      _ when room >= titleWidth => (candidate.title, right, titleWidth),
      _ when canHangLeft => (candidate.title, leftOfSymbol, titleWidth),
      _ when room >= _minCutNameWidth && candidate.marker != null => (
        candidate.title,
        right,
        room,
      ),
      _ when room >= shortWidth => (candidate.shortTitle, right, shortWidth),
      _ => ('', right, 0.0),
    };
    final sign = RowSign(
      target: candidate.target,
      marker: candidate.marker,
      label: label,
      x: candidate.x,
      symbol: symbol,
      labelLeft: left,
      labelWidth: width,
    );
    _freeUntil = math.min(_freeUntil, sign.left - _gap);
    return sign;
  }
}
