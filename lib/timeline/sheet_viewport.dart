import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show mapEquals;

import 'row_layout.dart';
import 'timeline_geometry.dart';

enum OffscreenSide { above, below }

class SheetViewport {
  const SheetViewport._({
    required this.duration,
    required this.width,
    required this.height,
    required this.rowSeconds,
    required this.scrollY,
    required this.hasDefaultZoom,
    required this.emphasis,
    required this.chordSeconds,
  });

  factory SheetViewport.initial(
    Duration duration,
    double width,
    double height, {
    Duration focus = Duration.zero,
    double chordSeconds = double.infinity,
  }) {
    final sheet = SheetViewport._(
      duration: duration,
      width: width,
      height: height,
      rowSeconds: 1,
      scrollY: 0,
      hasDefaultZoom: true,
      emphasis: const {0: 1},
      chordSeconds: chordSeconds,
    );
    return sheet._withRowSeconds(
      sheet._defaultRowSeconds,
      focus: focus,
      isDefault: true,
    );
  }

  static const _slimHeight = 58.0;
  static const _denseSlimHeight = 64.0;
  static const _comfortableFocusHeight = 120.0;
  static const _slimRowsBesideFocus = 2;
  static const _comfortablePixelsPerSecond = 10.0;
  static const _maxComfortablePixelsPerSecond = 20.0;
  static const _comfortablePixelsPerChord = 48.0;
  static const _maxPixelsPerSecond = 500.0;
  static const _roundRowSeconds = [
    ...[1.0, 2.0, 5.0, 10.0, 15.0, 20.0, 30.0, 40.0, 60.0],
    ...[90.0, 120.0, 180.0, 300.0, 600.0],
  ];

  final Duration duration;
  final double width;
  final double height;
  final double rowSeconds;
  final double scrollY;
  final bool hasDefaultZoom;
  final Map<int, double> emphasis;
  final double chordSeconds;

  double get _innerWidth => math.max(1, width - TimelineViewport.insets);
  double get _pixelsPerSecondForChords =>
      _comfortablePixelsPerChord / chordSeconds;
  bool get isDense => _pixelsPerSecondForChords > _comfortablePixelsPerSecond;
  double get _songSeconds =>
      math.max(0.001, duration.inMicroseconds / Duration.microsecondsPerSecond);

  double get focusHeight => (height - _slimRowsBesideFocus * slimHeight).clamp(
    height.clamp(RowLayout.minFocusHeight, _comfortableFocusHeight),
    RowLayout.maxFocusHeight,
  );
  double get slimHeight => isDense ? _denseSlimHeight : _slimHeight;
  double get _extraHeight => focusHeight - slimHeight;

  int get rowCount => math.max(1, (_songSeconds / rowSeconds - 1e-6).ceil());
  double get contentHeight => rowCount * slimHeight + _extraHeight;
  double get maxScroll => math.max(0, contentHeight - height);

  int get _rowsThatFit =>
      1 + math.max(0, ((height - focusHeight) / slimHeight).floor());

  double get _wholeRowSeconds {
    final exact = _songSeconds / _rowsThatFit;
    return _roundRowSeconds.firstWhere(
      (seconds) => seconds >= exact,
      orElse: () => exact,
    );
  }

  double get _minRowSeconds =>
      math.min(_wholeRowSeconds, _innerWidth / _maxPixelsPerSecond);

  double get _defaultRowSeconds {
    final comfortable =
        _innerWidth /
        _pixelsPerSecondForChords.clamp(
          _comfortablePixelsPerSecond,
          _maxComfortablePixelsPerSecond,
        );
    final widest = _roundRowSeconds.lastWhere(
      (seconds) => seconds <= comfortable,
      orElse: () => _roundRowSeconds.first,
    );
    return math.min(widest, _wholeRowSeconds);
  }

  bool get isWhole => rowSeconds >= _wholeRowSeconds * 0.9999;
  bool get isZoomedIn => rowSeconds < _defaultRowSeconds * 0.99;
  bool get canZoomIn => rowSeconds > _minRowSeconds * 1.001;

  SheetViewport _with({
    double? rowSeconds,
    double? scrollY,
    bool? hasDefaultZoom,
    Map<int, double>? emphasis,
  }) {
    SheetViewport build(double scrollY) => SheetViewport._(
      duration: duration,
      width: width,
      height: height,
      rowSeconds: rowSeconds ?? this.rowSeconds,
      scrollY: scrollY,
      hasDefaultZoom: hasDefaultZoom ?? this.hasDefaultZoom,
      emphasis: emphasis ?? this.emphasis,
      chordSeconds: chordSeconds,
    );
    final maxScroll = build(0).maxScroll;
    return build((scrollY ?? this.scrollY).clamp(0, maxScroll).toDouble());
  }

  SheetViewport _withRowSeconds(
    double seconds, {
    required Duration focus,
    bool isDefault = false,
  }) => _with(
    rowSeconds: seconds.clamp(_minRowSeconds, _wholeRowSeconds).toDouble(),
    hasDefaultZoom: isDefault,
  ).focusedOn(focus);

  SheetViewport scrolledTo(double y) => _with(scrollY: y);

  SheetViewport focusedOn(Duration time) => focusedOnRow(rowIndexOf(time));

  SheetViewport focusedOnRow(int index) =>
      emphasis.length == 1 && emphasis.containsKey(index)
      ? this
      : _with(emphasis: {index: 1});

  SheetViewport focusedKeepingCentre(Duration time) {
    final target = focusedOn(time);
    final centre = _rowIndexNear(height / 2);
    return target.scrolledTo(scrollY + target._topOf(centre) - _topOf(centre));
  }

  SheetViewport zoomed(
    double factor, {
    required Duration around,
    required Duration focus,
  }) => _withRowSeconds(
    rowSeconds / factor,
    focus: focus,
  )._keeping(around, rowOf(around).top);

  SheetViewport zoomedIn({required Duration around, required Duration focus}) {
    final isWiderThanDefault = rowSeconds > _defaultRowSeconds * 1.01;
    final next = isWiderThanDefault
        ? _defaultRowSeconds
        : _roundRowSeconds.lastWhere(
            (seconds) => seconds <= rowSeconds / 2,
            orElse: () => rowSeconds / 2,
          );
    return zoomed(rowSeconds / next, around: around, focus: focus);
  }

  SheetViewport whole({required Duration focus}) =>
      _withRowSeconds(_wholeRowSeconds, focus: focus).scrolledTo(0);

  SheetViewport _keeping(Duration time, double top) =>
      scrolledTo(_topOf(rowIndexOf(time)) - top);

  SheetViewport adaptedTo(
    Duration newDuration,
    double newWidth,
    double newHeight, {
    required Duration focus,
    double chordSeconds = double.infinity,
  }) {
    final isUnchanged =
        newDuration == duration && newWidth == width && newHeight == height;
    if (isUnchanged) return this;
    final initial = SheetViewport.initial(
      newDuration,
      newWidth,
      newHeight,
      focus: focus,
      chordSeconds: chordSeconds,
    );
    if (duration == Duration.zero) return initial;
    final topTime = visibleRows.first.viewport.span.from;
    final resized = hasDefaultZoom
        ? initial
        : initial._withRowSeconds(
            isWhole ? initial._wholeRowSeconds : rowSeconds,
            focus: focus,
          );
    return resized._keeping(topTime, 0);
  }

  int rowIndexOf(Duration time) {
    final seconds = time.inMicroseconds / Duration.microsecondsPerSecond;
    final index = (seconds / rowSeconds + 1e-6).floor();
    return index.clamp(0, rowCount - 1);
  }

  Duration _rowStart(int index) => Duration(
    microseconds: (index * rowSeconds * Duration.microsecondsPerSecond).round(),
  );

  double _emphasisOf(int index) => emphasis[index] ?? 0;
  double _heightOf(int index) => slimHeight + _extraHeight * _emphasisOf(index);

  double _topOf(int index) {
    var emphasisAbove = 0.0;
    for (final MapEntry(:key, :value) in emphasis.entries) {
      if (key < index) emphasisAbove += value;
    }
    return index * slimHeight + emphasisAbove * _extraHeight;
  }

  TimelineRow _row(int index) => TimelineRow(
    index: index,
    top: _topOf(index) - scrollY,
    viewport: TimelineViewport(
      span: (
        from: _rowStart(index),
        to: index == rowCount - 1 ? duration : _rowStart(index + 1),
      ),
      duration: duration,
      width: width,
      height: _heightOf(index),
      focusHeight: focusHeight,
      emphasis: _emphasisOf(index),
      isDense: isDense,
      pixelsPerMicrosecond:
          _innerWidth / rowSeconds / Duration.microsecondsPerSecond,
    ),
  );

  int _rowIndexNear(double y) {
    final target = y + scrollY;
    var index = ((target - _extraHeight) / slimHeight).floor().clamp(
      0,
      rowCount - 1,
    );
    while (index < rowCount - 1 && _topOf(index + 1) <= target) {
      index++;
    }
    return index;
  }

  TimelineRow rowOf(Duration time) => _row(rowIndexOf(time));

  TimelineRow rowEndingAt(Duration time) {
    final row = rowOf(time);
    final startsRow = time == row.viewport.span.from;
    return startsRow && row.index > 0 ? _row(row.index - 1) : row;
  }

  TimelineRow rowNear(double y) => _row(_rowIndexNear(y));

  List<TimelineRow> get visibleRows => [
    for (var i = _rowIndexNear(0); i <= _rowIndexNear(height - 0.01); i++)
      _row(i),
  ];

  bool showsRowOf(Duration time) => _showsRow(rowIndexOf(time));

  OffscreenSide? offscreenSideOf(Duration time) {
    final index = rowIndexOf(time);
    final middle = _topOf(index) - scrollY + _heightOf(index) / 2;
    if (middle < 0) return OffscreenSide.above;
    return middle > height ? OffscreenSide.below : null;
  }

  bool _showsRow(int index) {
    final top = _topOf(index) - scrollY;
    return top >= -1 && top + _heightOf(index) <= height + 1;
  }

  SheetViewport following(Duration time) {
    final focused = focusedOn(time);
    final current = rowIndexOf(time);
    final next = math.min(current + 1, rowCount - 1);
    if (focused._showsRow(current) && focused._showsRow(next)) return focused;
    return focused.scrolledTo(focused._topOf(current));
  }

  static SheetViewport lerp(SheetViewport from, SheetViewport to, double t) {
    if (t >= 1) return to;
    return to._with(
      scrollY: lerpDouble(from.scrollY, to.scrollY, t),
      emphasis: {
        for (final index in {...from.emphasis.keys, ...to.emphasis.keys})
          index: lerpDouble(from._emphasisOf(index), to._emphasisOf(index), t)!,
      },
    );
  }

  double distanceTo(SheetViewport other) =>
      other.rowSeconds == rowSeconds && mapEquals(other.emphasis, emphasis)
      ? (scrollY - other.scrollY).abs()
      : double.infinity;

  @override
  bool operator ==(Object other) =>
      other is SheetViewport &&
      other.duration == duration &&
      other.width == width &&
      other.height == height &&
      other.rowSeconds == rowSeconds &&
      other.scrollY == scrollY &&
      other.hasDefaultZoom == hasDefaultZoom &&
      other.chordSeconds == chordSeconds &&
      mapEquals(other.emphasis, emphasis);
  @override
  int get hashCode =>
      Object.hash(duration, width, height, rowSeconds, scrollY, hasDefaultZoom);
}
