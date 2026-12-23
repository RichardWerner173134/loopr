import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'text_painter_cache.dart';
import 'timeline_formats.dart';
import 'timeline_geometry.dart';

class TimelineStyle {
  const TimelineStyle({
    required this.theme,
    required this.textScaler,
    required this.l10n,
    required this.texts,
  });

  final ThemeData theme;
  final TextScaler textScaler;
  final AppLocalizations l10n;
  final TextPainterCache texts;

  @override
  bool operator ==(Object other) =>
      other is TimelineStyle &&
      other.theme == theme &&
      other.textScaler == textScaler &&
      other.l10n == l10n &&
      other.texts == texts;
  @override
  int get hashCode => Object.hash(theme, textScaler, l10n, texts);
}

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
  static const _minLabelledFlagWidth = 26.0;
  static const _flagPadding = 7.0;

  late final TimelineLayout _layout = scene.layout;
  late final TimelineViewport _viewport = scene.viewport;
  late final ColorScheme _colors = style.theme.colorScheme;
  late final TextTheme _textTheme = style.theme.textTheme;

  void paint(Canvas canvas, Size size) {
    _paintChordLane(canvas, size);
    _paintLoopArea(canvas);
    _paintBar(canvas);
    _paintRuler(canvas, size);
    _paintLoopEdges(canvas);
    _paintMarkerStems(canvas);
    _paintMarkers(canvas, size);
    _paintGrips(canvas);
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

  void _paintLoopArea(Canvas canvas) {
    final loop = scene.loop;
    if (loop == null) return;
    final left = _viewport.leftOf(loop.start);
    final right = _viewport.rightOf(loop.end);
    if (right <= left) return;
    canvas
      ..drawRect(
        Rect.fromLTRB(left, _layout.trackTop, right, _layout.barY),
        Paint()..color = _colors.primary.withValues(alpha: 0.28),
      )
      ..drawRect(
        Rect.fromLTRB(left, _layout.trackTop, right, _layout.trackTop + 2),
        Paint()..color = _colors.primary,
      );
  }

  void _paintBar(Canvas canvas) {
    void paintSpan(double left, double right, Color color) {
      if (right <= left) return;
      final half = _layout.barThickness / 2;
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          _layout.barY - half,
          right,
          _layout.barY + half,
          Radius.circular(half),
        ),
        Paint()..color = color,
      );
    }

    final span = _viewport.span;
    paintSpan(
      _viewport.timeToX(span?.from ?? Duration.zero),
      _viewport.timeToX(span?.to ?? _viewport.duration),
      _colors.surfaceContainerHighest,
    );
    final loop = scene.loop;
    if (loop == null) return;
    paintSpan(
      _viewport.leftOf(loop.start),
      _viewport.rightOf(loop.end),
      _colors.primary,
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
        Rect.fromLTRB(
          x - 0.5,
          _layout.barY + _layout.barThickness / 2 + 2,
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

  void _paintMarkers(Canvas canvas, Size size) {
    for (final flag in scene.flags) {
      if (flag.right < 0 || flag.x > size.width) continue;
      final isBound = scene.isBoundToLoop(flag.marker);
      _paintFlag(canvas, flag);
      final name = flag.marker.name ?? '';
      if (name.isEmpty || flag.width < _minLabelledFlagWidth) continue;
      _paintText(
        canvas,
        name,
        Offset(flag.x + _flagPadding, flag.centerY),
        _textTheme.labelLarge,
        isBound ? _colors.onPrimary : _colors.onTertiary,
        maxWidth: flag.width - _flagPadding - 2,
      );
    }
  }

  Color _flagColor(MarkerFlag flag) =>
      scene.isBoundToLoop(flag.marker) ? _colors.primary : _colors.tertiary;

  void _paintMarkerStems(Canvas canvas) {
    for (final flag in scene.flags) {
      final top = flag.centerY - _layout.flagHeight / 2;
      canvas.drawRect(
        Rect.fromLTRB(flag.x - 1.5, top, flag.x + 1.5, _layout.barY),
        Paint()..color = _flagColor(flag),
      );
    }
  }

  void _paintFlag(Canvas canvas, MarkerFlag flag) {
    final half = _layout.flagHeight / 2;
    final top = flag.centerY - half;
    final bottom = flag.centerY + half;
    final paint = Paint()..color = _flagColor(flag);
    final hasName = (flag.marker.name ?? '').isNotEmpty;
    if (hasName) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          flag.x - 1.5,
          top,
          flag.right,
          bottom,
          topRight: const Radius.circular(5),
          bottomRight: const Radius.circular(5),
        ),
        paint,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(flag.x, top)
          ..lineTo(flag.right, flag.centerY)
          ..lineTo(flag.x, bottom)
          ..close(),
        paint,
      );
    }
  }

  Iterable<({Duration time, bool isStart, bool isPending})>
  get _visibleLoopEdges sync* {
    final loop = scene.loop;
    if (loop != null) {
      for (final isStart in const [true, false]) {
        if (!scene.showsLoopEdge(isStart: isStart)) continue;
        final time = isStart ? loop.start : loop.end;
        yield (time: time, isStart: isStart, isPending: false);
      }
    }
    final pending = pendingLoopStart;
    if (pending != null && _viewport.beginsHere(pending)) {
      yield (time: pending, isStart: true, isPending: true);
    }
  }

  void _paintLoopEdges(Canvas canvas) {
    for (final edge in _visibleLoopEdges) {
      final x = _viewport.timeToX(edge.time);
      canvas.drawRect(
        Rect.fromLTRB(
          x - 1.5,
          _layout.trackTop,
          x + 1.5,
          _layout.barY + _layout.gripHeight / 2,
        ),
        Paint()..color = _colors.primary,
      );
    }
  }

  void _paintGrips(Canvas canvas) {
    for (final edge in _visibleLoopEdges) {
      _paintGrip(
        canvas,
        edge.time,
        isStart: edge.isStart,
        isPending: edge.isPending,
      );
    }
  }

  void _paintGrip(
    Canvas canvas,
    Duration time, {
    required bool isStart,
    required bool isPending,
  }) {
    final center = Offset(scene.gripXAt(time, isStart: isStart), _layout.barY);
    final rect = Rect.fromCenter(
      center: center,
      width: _layout.gripWidth,
      height: _layout.gripHeight,
    );
    const round = Radius.circular(8);
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: isStart ? round : Radius.zero,
      bottomLeft: isStart ? round : Radius.zero,
      topRight: isStart ? Radius.zero : round,
      bottomRight: isStart ? Radius.zero : round,
    );
    final primary = Paint()..color = _colors.primary;
    canvas.drawRRect(shape, primary);
    if (isPending) {
      canvas.drawRRect(
        shape.deflate(2),
        Paint()..color = _colors.surfaceContainerHigh,
      );
    }
    _paintText(
      canvas,
      isStart ? style.l10n.timelineLoopStart : style.l10n.timelineLoopEnd,
      center,
      _textTheme.titleSmall,
      isPending ? _colors.primary : _colors.onPrimary,
      isCentered: true,
    );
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
