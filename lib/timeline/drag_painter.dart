import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'bookmark_shape.dart';
import 'row_signs.dart';
import 'sheet_viewport.dart';
import 'sign_painter.dart';
import 'timeline_geometry.dart';
import 'timeline_input.dart';
import 'timeline_scene.dart';
import 'timeline_style.dart';

class DragPainter extends CustomPainter {
  DragPainter({
    required this.drag,
    required this.content,
    required this.view,
    required this.style,
  }) : super(repaint: view);

  static const _gripRadius = 16.0;
  static const _flagHeight = 32.0;
  static const _flagAboveLine = 106.0;
  static const _stemWidth = 2.5;
  static const _startPadding = 11.0;
  static const _endPadding = 10.0;
  static const _nameGap = 24.0;

  final DragDraft drag;
  final TimelineScene content;
  final ValueListenable<SheetViewport> view;
  final TimelineStyle style;

  bool get _isLoopHandle => drag.target is LoopHandleTarget;
  Color get _fill =>
      _isLoopHandle ? style.colors.primary : style.colors.onSurface;
  Color get _onFill =>
      _isLoopHandle ? style.colors.onPrimary : style.colors.surface;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    if (drag.target is! ChordTarget) _paintFormerPlace(canvas);
    final row = _rowOf(drag.position);
    final scene = content.withViewport(row.viewport);
    final x = row.viewport.timeToX(drag.position);
    final lineY = row.top + scene.layout.lineY;
    _paintFlag(canvas, size, x: x, lineY: lineY);
    if (drag.target is! ChordTarget) _paintGrip(canvas, Offset(x, lineY));
  }

  TimelineRow _rowOf(Duration time) {
    final endsLoop = switch (drag.target) {
      LoopHandleTarget(:final isStart) => !isStart,
      _ => false,
    };
    return endsLoop ? view.value.rowEndingAt(time) : view.value.rowOf(time);
  }

  void _paintFormerPlace(Canvas canvas) {
    final row = _rowOf(drag.target.position);
    final layout = content.withViewport(row.viewport).layout;
    final x = row.viewport.timeToX(drag.target.position);
    final outline = Paint()
      ..color = style.mutedColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas
      ..save()
      ..translate(0, row.top);
    final symbol = switch (drag.target) {
      LoopHandleTarget(:final isStart) => layout.handleSymbol(
        x,
        isStart: isStart,
      ),
      _ => layout.markerSymbol(x, bookmarkSize),
    };
    if (_isLoopHandle) {
      canvas.drawRRect(dropShape(symbol, edgeX: x), outline);
    } else {
      canvas.drawPath(bookmarkHangingFrom(symbol.topCenter), outline);
    }
    _paintFormerTime(canvas, row, symbol.right + 6);
    canvas.restore();
  }

  void _paintFormerTime(Canvas canvas, TimelineRow row, double left) {
    final label = formatTime(drag.target.position);
    final width = style
        .layout(label, style.formerTimeStyle, style.mutedColor)
        .width;
    final right = left + width;
    final scene = content.withViewport(row.viewport);
    bool covers(RowSign sign) =>
        !drag.moves(sign.target) &&
        sign.left < right + 6 &&
        sign.right > left - 6;
    final isGripNear =
        _rowOf(drag.position).index == row.index &&
        (row.viewport.timeToX(drag.position) - (left + right) / 2).abs() <
            width / 2 + _gripRadius + 6;
    if (right > row.viewport.width || isGripNear || scene.signs.any(covers)) {
      return;
    }
    style.paintText(
      canvas,
      label,
      style.formerTimeStyle,
      style.mutedColor,
      Offset(left, scene.layout.markerLabelBaseline),
    );
  }

  String get _name => switch (drag.target) {
    ChordTarget(:final chord) => chord.chord.label,
    MarkerTarget(:final marker) => (marker.name ?? '').trim(),
    LoopHandleTarget(:final loop, :final isStart) => _markerName(
      isStart ? loop.startMarkerId : loop.endMarkerId,
    ),
  };

  String _markerName(int? id) {
    for (final marker in content.markers) {
      if (id != null && marker.id == id) return (marker.name ?? '').trim();
    }
    return '';
  }

  void _paintFlag(
    Canvas canvas,
    Size size, {
    required double x,
    required double lineY,
  }) {
    final name = style.layout(
      _name,
      style.draggedNameStyle,
      _onFill,
      maxWidth: size.width * 0.5,
    );
    final time = style.layout(
      formatTime(drag.position),
      style.draggedTimeStyle,
      _onFill,
    );
    final nameWidth = _name.isEmpty ? 0.0 : name.width + _nameGap;
    final width = _startPadding + nameWidth + time.width + _endPadding;
    final opensLeft = x + width > size.width - 4 && x - width >= 4;
    final stemLeft = x - _stemWidth / 2;
    final left = opensLeft
        ? stemLeft + _stemWidth - width
        : math.min(stemLeft, size.width - width - 4);
    final top = math.max(0.0, lineY - _flagAboveLine);
    final fill = Paint()..color = _fill;
    const round = Radius.circular(10);
    canvas
      ..drawRect(
        Rect.fromLTRB(stemLeft, top, stemLeft + _stemWidth, lineY),
        fill,
      )
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, top, width, _flagHeight),
          topLeft: opensLeft ? round : Radius.zero,
          bottomLeft: opensLeft ? round : Radius.zero,
          topRight: opensLeft ? Radius.zero : round,
          bottomRight: opensLeft ? Radius.zero : round,
        ),
        fill,
      );
    final baseline = top + _flagHeight / 2 + 6;
    if (_name.isNotEmpty) {
      name.paintAtBaseline(canvas, Offset(left + _startPadding, baseline));
    }
    time.paintAtBaseline(
      canvas,
      Offset(left + width - _endPadding - time.width, baseline),
    );
  }

  void _paintGrip(Canvas canvas, Offset onLine) {
    final center = onLine.translate(0, _gripRadius + 1);
    final isBookmark = switch (drag.target) {
      LoopHandleTarget(:final loop, :final isStart) =>
        (isStart ? loop.startMarkerId : loop.endMarkerId) != null,
      _ => true,
    };
    canvas.drawCircle(center, _gripRadius, Paint()..color = _fill);
    paintSignIcon(canvas, center, _onFill, isBookmark: isBookmark);
  }

  @override
  bool shouldRepaint(DragPainter old) =>
      drag != old.drag ||
      view != old.view ||
      content != old.content ||
      style != old.style;
}
