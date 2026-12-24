import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'sheet_viewport.dart';
import 'timeline_geometry.dart';
import 'timeline_input.dart';
import 'timeline_row_painter.dart';
import 'timeline_row_semantics.dart';
import 'timeline_scene.dart';
import 'timeline_style.dart';

typedef _SceneInRow = ({TimelineRow row, TimelineScene scene});

class TimelinePainter extends CustomPainter {
  TimelinePainter({
    required this.content,
    required this.view,
    required this.pendingLoopStart,
    required this.drag,
    required this.style,
    required this.onSeek,
    required this.onLongPress,
    required this.onLoopChanged,
    this.areChordsTappable = false,
  }) : super(repaint: view);

  final TimelineScene content;
  final ValueListenable<SheetViewport> view;
  final Duration? pendingLoopStart;
  final DragDraft? drag;
  final TimelineStyle style;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<TimelineTarget> onLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;
  final bool areChordsTappable;

  SheetViewport? _arrangedView;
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
        canvas: canvas,
        scene: scene,
        isOpeningLoop: pendingLoopStart != null,
        drag: drag,
        style: style,
        areChordsTappable: areChordsTappable,
      ).paint();
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(TimelinePainter old) =>
      !content.hasSameContentAs(old.content) ||
      view != old.view ||
      pendingLoopStart != old.pendingLoopStart ||
      drag != old.drag ||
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
