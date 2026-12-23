import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'loop_brace_painter.dart';
import 'marker_flag_painter.dart';
import 'timeline_formats.dart';
import 'timeline_geometry.dart';
import 'timeline_style.dart';

class TimelineRowPainter {
  TimelineRowPainter({
    required this.scene,
    required this.pendingLoopStart,
    required this.dragged,
    required this.style,
  });

  final TimelineScene scene;
  final Duration? pendingLoopStart;
  final TimelineTarget? dragged;
  final TimelineStyle style;

  static const _minLabelledChipWidth = 20.0;
  static const _crowdedChipWidth = 8.0;
  static const _minTextShrink = 0.6;
  static const _strengthWhileOpeningAnotherLoop = 0.35;

  late final TimelineLayout _layout = scene.layout;
  late final TimelineViewport _viewport = scene.viewport;
  late final ColorScheme _colors = style.theme.colorScheme;
  late final TextTheme _textTheme = style.theme.textTheme;

  void paint(Canvas canvas, Size size) {
    _paintChordLane(canvas, size);
    _paintTrack(canvas);
    _paintRuler(canvas, size);
    _paintLoopAndMarkers(canvas);
  }

  void _paintTrack(Canvas canvas) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      _layout.trackRect(_viewport),
      TimelineLayout.trackRadius,
    ),
    Paint()..color = _colors.surfaceContainer,
  );

  void _paintLoopAndMarkers(Canvas canvas) {
    final brace = LoopBracePainter(
      canvas: canvas,
      viewport: _viewport,
      layout: _layout,
      colors: _colors,
      strength: pendingLoopStart == null ? 1 : _strengthWhileOpeningAnotherLoop,
    );
    final flags = MarkerFlagPainter(
      canvas: canvas,
      scene: scene,
      dragged: dragged,
      style: style,
    );
    final loop = scene.loop;
    if (loop != null) brace.paintTint(loop.start, loop.end);
    flags.paintLines();
    if (loop != null) _paintBrace(brace, loop);
    flags.paintFlags();
  }

  void _paintBrace(LoopBracePainter brace, LoopRegion loop) {
    brace.paintBar(loop.start, loop.end);
    for (final isStart in const [true, false]) {
      if (!scene.showsLoopEdge(isStart: isStart)) continue;
      brace.paintHandle(
        isStart ? loop.start : loop.end,
        isStart: isStart,
        isLifted: switch (dragged) {
          LoopHandleTarget(isStart: final draggedStart) =>
            draggedStart == isStart,
          _ => false,
        },
      );
    }
  }

  void _paintChordLane(Canvas canvas, Size size) {
    final lane = Rect.fromLTRB(0, 2, size.width, _layout.chordLaneHeight - 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lane, const Radius.circular(8)),
      Paint()..color = _colors.surfaceContainerHigh,
    );
    for (var i = 0; i < scene.chords.length; i++) {
      final from = scene.chords[i].position;
      final to = i + 1 < scene.chords.length
          ? scene.chords[i + 1].position
          : _viewport.duration;
      final left = _viewport.leftOf(from);
      final right = _viewport.rightOf(to);
      if (left <= size.width && right >= 0 && right > left) {
        canvas.drawRect(
          Rect.fromLTRB(left, lane.bottom - 4, right, lane.bottom),
          Paint()..color = _colors.secondaryContainer,
        );
      }
      final isChipVisible =
          _viewport.beginsHere(from) &&
          left <= size.width &&
          left + scene.chordChipWidth(i) >= 0;
      if (isChipVisible) _paintChordChip(canvas, lane, i);
    }
  }

  void _paintChordChip(Canvas canvas, Rect lane, int i) {
    final left = scene.chordX(i);
    final width = scene.chordChipWidth(i);
    if (width < _minLabelledChipWidth) {
      canvas.drawRect(
        Rect.fromLTRB(left, lane.top + 8, left + 2, lane.bottom),
        Paint()
          ..color = _colors.secondary.withValues(
            alpha: width < _crowdedChipWidth ? 0.35 : 1,
          ),
      );
      return;
    }
    final isDragged = switch (dragged) {
      ChordTarget(:final chord) => isSameChord(chord, scene.chords[i]),
      _ => false,
    };
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, lane.top + 4, width, lane.height - 8),
        const Radius.circular(6),
      ),
      Paint()
        ..color = isDragged ? _colors.secondary : _colors.secondaryContainer,
    );
    _paintText(
      canvas,
      scene.chords[i].chord.label,
      Offset(left + 5, lane.center.dy),
      _textTheme.titleSmall,
      isDragged ? _colors.onSecondary : _colors.onSecondaryContainer,
      maxWidth: width - 8,
      shrinksToFit: true,
    );
  }

  void _paintRuler(Canvas canvas, Size size) {
    final step = rulerStep(
      _viewport.pixelsPerMicrosecond,
      minGap: style.textScaler.scale(60 * _layout.textScale),
    );
    final firstTick =
        _viewport.xToTime(0).inMicroseconds ~/ step.inMicroseconds;
    final lastVisible = _viewport.xToTime(size.width);
    final needsFraction = step < const Duration(seconds: 1);
    final tickPaint = Paint()..color = _colors.outline;
    for (var time = step * firstTick; time <= lastVisible; time += step) {
      if (!_viewport.beginsHere(time)) continue;
      final x = _viewport.timeToX(time);
      canvas.drawRect(
        Rect.fromLTRB(x - 0.5, _layout.trackTop, x + 0.5, _layout.trackBottom),
        Paint()..color = _colors.outlineVariant.withValues(alpha: 0.5),
      );
      canvas.drawRect(
        Rect.fromLTRB(
          x - 0.5,
          _layout.trackBottom + 1,
          x + 0.5,
          size.height - _layout.rulerHeight,
        ),
        tickPaint,
      );
      _paintText(
        canvas,
        needsFraction
            ? formatPreciseTime(style.l10n, time, 1)
            : formatTime(time),
        Offset(x, size.height - _layout.rulerHeight / 2),
        _textTheme.labelSmall,
        _colors.onSurfaceVariant,
        isCentered: true,
      );
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset middleLeft,
    TextStyle? textStyle,
    Color color, {
    double maxWidth = double.infinity,
    bool isCentered = false,
    bool shrinksToFit = false,
  }) {
    final base = textStyle ?? const TextStyle();
    final painter = style.texts.layout(
      text,
      base.copyWith(
        color: color,
        fontSize: (base.fontSize ?? 14) * _layout.textScale,
      ),
      style.textScaler,
      maxWidth: shrinksToFit ? maxWidth / _minTextShrink : maxWidth,
    );
    final shrink = math.min(1.0, maxWidth / painter.width);
    canvas
      ..save()
      ..translate(middleLeft.dx, middleLeft.dy)
      ..scale(shrink);
    painter.paint(
      canvas,
      Offset(isCentered ? -painter.width / 2 : 0, -painter.height / 2),
    );
    canvas.restore();
  }
}
