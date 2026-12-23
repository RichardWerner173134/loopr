import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'timeline_geometry.dart';
import 'timeline_row_painter.dart';
import 'timeline_row_semantics.dart';

typedef _SceneInRow = ({TimelineRow row, TimelineScene scene});

class TimelinePainter extends CustomPainter {
  TimelinePainter({
    required this.content,
    required this.view,
    required this.pendingLoopStart,
    required this.dragged,
    required this.style,
    required this.onSeek,
    required this.onLongPress,
    required this.onLoopChanged,
  }) : super(repaint: view);

  final TimelineScene content;
  final ValueListenable<TimelineView> view;
  final Duration? pendingLoopStart;
  final TimelineTarget? dragged;
  final TimelineStyle style;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<TimelineTarget> onLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;

  TimelineView? _arrangedView;
  List<_SceneInRow> _arranged = const [];

  List<_SceneInRow> get _rows {
    if (_arrangedView != view.value) {
      _arrangedView = view.value;
      _arranged = [
        for (final row in view.value.visibleRows)
          (row: row, scene: content.withViewport(row.viewport)),
      ];
    }
    return _arranged;
  }

  List<TimelineScene> get scenes => [
    for (final (:scene, row: _) in _rows) scene,
  ];
  TimelineScene get scene => _rows.first.scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    for (final (:row, :scene) in _rows) {
      final rowSize = Size(size.width, row.height);
      canvas
        ..save()
        ..translate(0, row.top)
        ..clipRect(Offset.zero & rowSize);
      TimelineRowPainter(
        scene: scene,
        pendingLoopStart: pendingLoopStart,
        dragged: dragged,
        style: style,
      ).paint(canvas, rowSize);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(TimelinePainter old) =>
      !content.hasSameContentAs(old.content) ||
      view != old.view ||
      pendingLoopStart != old.pendingLoopStart ||
      dragged != old.dragged ||
      style != old.style;

  @override
  bool shouldRebuildSemantics(TimelinePainter oldDelegate) => true;

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final (:row, :scene) in _rows)
          for (final node in _semanticsOf(scene).nodes)
            if (node.rect
                .shift(Offset(0, row.top))
                .overlaps(Offset.zero & size))
              CustomPainterSemantics(
                key: node.key,
                rect: node.rect
                    .shift(Offset(0, row.top))
                    .intersect(Offset.zero & size),
                properties: node.properties,
              ),
      ];

  TimelineRowSemantics _semanticsOf(TimelineScene scene) =>
      TimelineRowSemantics(
        scene: scene,
        pendingLoopStart: pendingLoopStart,
        l10n: style.l10n,
        onSeek: onSeek,
        onLongPress: onLongPress,
        onLoopChanged: onLoopChanged,
      );
}

class PlayheadPainter extends CustomPainter {
  PlayheadPainter({
    required this.position,
    required this.view,
    required this.color,
    required this.outline,
  }) : super(repaint: Listenable.merge([position, view]));

  final ValueListenable<Duration> position;
  final ValueListenable<TimelineView> view;
  final Color color;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final time = clampTime(position.value, view.value.duration);
    final row = view.value.rowOf(time);
    final layout = TimelineLayout(row.height);
    final knob = layout.gripWidth / 3;
    final x = row.viewport.timeToX(time);
    if (x < -knob || x > size.width + knob) return;
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(0, row.top);
    final line = Rect.fromLTRB(
      x - 1.5,
      0,
      x + 1.5,
      row.height - layout.rulerHeight,
    );
    canvas
      ..drawRect(line.inflate(1), Paint()..color = outline)
      ..drawRect(line, Paint()..color = color)
      ..drawPath(
        Path()
          ..moveTo(x - knob, 0)
          ..lineTo(x + knob, 0)
          ..lineTo(x, knob * 1.4)
          ..close(),
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(PlayheadPainter old) =>
      position != old.position ||
      view != old.view ||
      color != old.color ||
      outline != old.outline;
}
