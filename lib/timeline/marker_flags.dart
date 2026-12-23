import 'dart:math' as math;
import 'dart:ui' show Rect;

import '../domain/models.dart';
import 'timeline_geometry.dart';

typedef LabelMeasure = double Function(String label);

double estimateLabelWidth(String label) => label.length * 7.0;

class MarkerFlag {
  const MarkerFlag({
    required this.marker,
    required this.label,
    required this.x,
    required this.width,
    required this.centerY,
    required this.hangsLeft,
    this.isCompact = false,
  });

  final Marker marker;
  final String label;
  final double x;
  final double width;
  final double centerY;
  final bool hangsLeft;
  final bool isCompact;

  bool get isDot => label.isEmpty;
  double get left => hangsLeft ? x - width : x;
  double get right => left + width;
  double get top => centerY - height / 2;
  double get bottom => centerY + height / 2;
  Rect get rect => Rect.fromLTRB(left, top, right, bottom);
  double get height => isDot ? dotSize : TimelineLayout.flagHeight;

  static const dotSize = 8.0;
}

class MarkerFlagArranger {
  MarkerFlagArranger({
    required this.viewport,
    required this.layout,
    required this.measure,
  });

  final TimelineViewport viewport;
  final TimelineLayout layout;
  final LabelMeasure measure;
  late final double _rightLimit =
      viewport.timeToX(viewport.span?.to ?? viewport.duration) +
      TimelineViewport.inset -
      _gap / 2;
  late final List<double> _nextLeft = List.filled(
    layout.flagLevels,
    _rightLimit,
  );

  static const _gap = 4.0;
  static const _padding = 7.0;
  static const _compactPadding = 3.0;
  static const _maxNameWidth = 132.0;
  static const _minNameWidth = 40.0;
  static const _minNumberWidth = TimelineLayout.flagHeight;

  List<MarkerFlag> arrange(List<Marker> sortedMarkers) => [
    for (var i = sortedMarkers.length - 1; i >= 0; i--)
      if (viewport.beginsHere(sortedMarkers[i].position))
        _place(
          sortedMarkers[i],
          number: '${i + 1}',
          previousX: i == 0
              ? double.negativeInfinity
              : viewport.timeToX(sortedMarkers[i - 1].position),
        ),
  ].reversed.toList();

  double _paddedWidth(String label) =>
      math.max(_minNumberWidth, measure(label) + 2 * _padding);

  MarkerFlag _place(
    Marker marker, {
    required String number,
    required double previousX,
  }) {
    final x = viewport.timeToX(marker.position);
    final name = (marker.name ?? '').trim();
    final numberWidth = _paddedWidth(number);
    final nameWidth = math.min(_maxNameWidth, _paddedWidth(name));
    final wantedWidth = name.isEmpty ? numberWidth : nameWidth;
    final level = _bestLevel(x, wantedWidth);
    if (_mustHangLeft(x, wantedWidth, previousX)) {
      _nextLeft[level] = x - wantedWidth - _gap;
      return MarkerFlag(
        marker: marker,
        label: name.isEmpty ? number : name,
        x: x,
        width: wantedWidth,
        centerY: layout.flagY(level),
        hangsLeft: true,
      );
    }
    final room = _nextLeft[level] - x;
    final compactWidth = measure(number) + 2 * _compactPadding;
    final (label, width) = switch (room) {
      _ when name.isNotEmpty && room >= math.min(nameWidth, _minNameWidth) => (
        name,
        math.min(nameWidth, room),
      ),
      _ when room >= numberWidth => (number, numberWidth),
      _ when room + _gap / 2 >= compactWidth => (number, compactWidth),
      _ => ('', MarkerFlag.dotSize),
    };
    _nextLeft[level] = math.min(_nextLeft[level], x - _gap);
    return MarkerFlag(
      marker: marker,
      label: label,
      x: x,
      width: width,
      centerY: layout.flagY(level),
      hangsLeft: false,
      isCompact: width == compactWidth,
    );
  }

  bool _mustHangLeft(double x, double wantedWidth, double previousX) {
    final left = x - wantedWidth;
    return x + wantedWidth > _rightLimit &&
        left >= _gap &&
        left >= previousX + _minNumberWidth + _gap;
  }

  int _bestLevel(double x, double wantedWidth) {
    var roomiest = 0;
    for (final (level, nextLeft) in _nextLeft.indexed) {
      if (x + wantedWidth <= nextLeft) return level;
      if (nextLeft > _nextLeft[roomiest]) roomiest = level;
    }
    return roomiest;
  }
}
