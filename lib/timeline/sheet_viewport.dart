import 'dart:math' as math;

import 'timeline_geometry.dart';

class SheetViewport implements TimelineView {
  const SheetViewport._({
    required this.duration,
    required this.width,
    required this.height,
    required this.rowSeconds,
    required this.scrollY,
    required this.hasDefaultZoom,
  });

  factory SheetViewport.initial(
    Duration duration,
    double width,
    double height,
  ) {
    final sheet = SheetViewport._(
      duration: duration,
      width: width,
      height: height,
      rowSeconds: 1,
      scrollY: 0,
      hasDefaultZoom: true,
    );
    return sheet._withRowSeconds(sheet._defaultRowSeconds, isDefault: true);
  }

  static const _idealRowHeight = 132.0;
  static const _minRowHeight = 112.0;
  static const _comfortablePixelsPerSecond = 14.0;
  static const _maxPixelsPerSecond =
      TimelineViewport.maxPixelsPerMicrosecond * Duration.microsecondsPerSecond;
  static const _roundRowSeconds = [
    ...[1.0, 2.0, 5.0, 10.0, 15.0, 20.0, 30.0, 40.0, 60.0],
    ...[90.0, 120.0, 180.0, 300.0, 600.0],
  ];

  @override
  final Duration duration;
  final double width;
  final double height;
  final double rowSeconds;
  final double scrollY;
  final bool hasDefaultZoom;

  double get _innerWidth => math.max(1, width - 2 * TimelineViewport.inset);
  double get _songSeconds =>
      math.max(0.001, duration.inMicroseconds / Duration.microsecondsPerSecond);

  int get _fullyVisibleRows => math.max(
    1,
    math.min(
      (height / _idealRowHeight).round(),
      (height / _minRowHeight).floor(),
    ),
  );

  double get rowHeight => _fullyVisibleRows == 1
      ? math.min(height, _minRowHeight)
      : height / _fullyVisibleRows;

  int get rowCount => math.max(1, (_songSeconds / rowSeconds - 1e-6).ceil());
  double get maxScroll => math.max(0, rowCount * rowHeight - height);

  double get _wholeRowSeconds => _songSeconds / _fullyVisibleRows;
  double get _minRowSeconds =>
      math.min(_wholeRowSeconds, _innerWidth / _maxPixelsPerSecond);

  double get _defaultRowSeconds {
    final comfortable = _innerWidth / _comfortablePixelsPerSecond;
    return _roundRowSeconds.lastWhere(
      (seconds) => seconds <= comfortable,
      orElse: () => _roundRowSeconds.first,
    );
  }

  @override
  bool get isWhole => rowSeconds >= _wholeRowSeconds * 0.9999;
  @override
  bool get canZoomIn => rowSeconds > _minRowSeconds * 1.001;

  SheetViewport _with({
    double? rowSeconds,
    double? scrollY,
    bool? hasDefaultZoom,
  }) {
    final zoomed = SheetViewport._(
      duration: duration,
      width: width,
      height: height,
      rowSeconds: rowSeconds ?? this.rowSeconds,
      scrollY: 0,
      hasDefaultZoom: hasDefaultZoom ?? this.hasDefaultZoom,
    );
    return SheetViewport._(
      duration: duration,
      width: width,
      height: height,
      rowSeconds: zoomed.rowSeconds,
      scrollY: (scrollY ?? this.scrollY).clamp(0, zoomed.maxScroll).toDouble(),
      hasDefaultZoom: zoomed.hasDefaultZoom,
    );
  }

  SheetViewport _withRowSeconds(double seconds, {bool isDefault = false}) =>
      _with(
        rowSeconds: seconds.clamp(_minRowSeconds, _wholeRowSeconds).toDouble(),
        hasDefaultZoom: isDefault,
      );

  SheetViewport scrolledTo(double y) => _with(scrollY: y);

  SheetViewport zoomed(double factor, {required Duration around}) =>
      _withRowSeconds(rowSeconds / factor)._keeping(around, rowOf(around).top);

  SheetViewport zoomedIn({required Duration around}) {
    final next = _roundRowSeconds.lastWhere(
      (seconds) => seconds < rowSeconds * 0.8,
      orElse: () => rowSeconds / 2,
    );
    return zoomed(rowSeconds / next, around: around);
  }

  SheetViewport get whole => _withRowSeconds(_wholeRowSeconds).scrolledTo(0);

  SheetViewport _keeping(Duration time, double top) =>
      scrolledTo(rowIndexOf(time) * rowHeight - top);

  SheetViewport adaptedTo(
    Duration newDuration,
    double newWidth,
    double newHeight,
  ) {
    final isUnchanged =
        newDuration == duration && newWidth == width && newHeight == height;
    if (isUnchanged) return this;
    final initial = SheetViewport.initial(newDuration, newWidth, newHeight);
    if (duration == Duration.zero) return initial;
    final topTime = visibleRows.first.viewport.span!.from;
    final resized = hasDefaultZoom
        ? initial
        : initial._withRowSeconds(
            isWhole ? initial._wholeRowSeconds : rowSeconds,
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

  TimelineRow _row(int index) => TimelineRow(
    top: index * rowHeight - scrollY,
    viewport: TimelineViewport.ofSpan(
      (
        from: _rowStart(index),
        to: index == rowCount - 1 ? duration : _rowStart(index + 1),
      ),
      duration: duration,
      width: width,
      height: rowHeight,
      pixelsPerMicrosecond:
          _innerWidth / rowSeconds / Duration.microsecondsPerSecond,
    ),
  );

  int _rowIndexNear(double y) =>
      ((y + scrollY) / rowHeight).floor().clamp(0, rowCount - 1);

  @override
  TimelineRow rowOf(Duration time) => _row(rowIndexOf(time));

  @override
  TimelineRow rowNear(double y) => _row(_rowIndexNear(y));

  @override
  List<TimelineRow> get visibleRows => [
    for (var i = _rowIndexNear(0); i <= _rowIndexNear(height - 0.01); i++)
      _row(i),
  ];

  bool showsRowOf(Duration time) => _showsRow(rowIndexOf(time));

  bool _showsRow(int index) {
    final top = index * rowHeight - scrollY;
    return top >= -1 && top + rowHeight <= height + 1;
  }

  SheetViewport following(Duration time) {
    final current = rowIndexOf(time);
    final next = math.min(current + 1, rowCount - 1);
    if (_showsRow(current) && _showsRow(next)) return this;
    return scrolledTo(current * rowHeight);
  }

  @override
  double distanceTo(TimelineView other) =>
      other is SheetViewport && other.rowSeconds == rowSeconds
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
      other.hasDefaultZoom == hasDefaultZoom;
  @override
  int get hashCode =>
      Object.hash(duration, width, height, rowSeconds, scrollY, hasDefaultZoom);
}
