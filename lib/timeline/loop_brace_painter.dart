import 'package:material_ui/material_ui.dart';

import 'timeline_geometry.dart';

class LoopBracePainter {
  LoopBracePainter({
    required this.canvas,
    required this.viewport,
    required this.layout,
    required this.colors,
    this.strength = 1,
  });

  final Canvas canvas;
  final TimelineViewport viewport;
  final TimelineLayout layout;
  final ColorScheme colors;
  final double strength;

  static const _tintOpacity = 0.16;
  static const _outerRadius = Radius.circular(5);
  static const _innerRadius = Radius.circular(1.5);

  late final Color _accent = Color.lerp(
    colors.surface,
    colors.primary,
    strength,
  )!;

  void paintTint(Duration from, Duration to) {
    final track = layout.trackRect(viewport);
    final area = Rect.fromLTRB(
      viewport.leftOf(from),
      track.top,
      viewport.rightOf(to),
      track.bottom,
    ).intersect(track);
    if (area.width <= 0) return;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(track, TimelineLayout.trackRadius))
      ..drawRect(
        area,
        Paint()
          ..color = colors.primary.withValues(alpha: _tintOpacity * strength),
      )
      ..restore();
  }

  void paintBar(Duration from, Duration to) {
    final left = viewport.leftOf(from);
    final right = viewport.rightOf(to);
    if (right <= left) return;
    final bar = Rect.fromLTRB(
      left,
      layout.braceTop,
      right,
      layout.braceTop + TimelineLayout.braceThickness,
    );
    canvas.drawRect(bar, Paint()..shader = _fadeAtRowBreaks(from, to, bar));
  }

  Shader _fadeAtRowBreaks(Duration from, Duration to, Rect bar) {
    final fade = TimelineViewport.inset / bar.width;
    final open = _accent.withValues(alpha: 0);
    return LinearGradient(
      colors: [
        viewport.leftOf(from) != viewport.timeToX(from) ? open : _accent,
        _accent,
        _accent,
        viewport.rightOf(to) != viewport.timeToX(to) ? open : _accent,
      ],
      stops: [0, fade.clamp(0, 0.5), 1 - fade.clamp(0, 0.5), 1],
    ).createShader(bar);
  }

  void paintHandle(
    Duration time, {
    required bool isStart,
    bool isLifted = false,
  }) {
    final x = viewport.timeToX(time);
    _paintEdgeLine(x, isStart: isStart);
    final resting = layout.handleRect(x, isStart: isStart);
    final rect = isLifted ? _lifted(resting, isStart: isStart) : resting;
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: isStart ? _outerRadius : Radius.zero,
      bottomLeft: isStart ? _outerRadius : _innerRadius,
      topRight: isStart ? Radius.zero : _outerRadius,
      bottomRight: isStart ? _innerRadius : _outerRadius,
    );
    if (isLifted) {
      canvas.drawShadow(Path()..addRRect(shape), colors.shadow, 6, false);
    }
    canvas
      ..drawRRect(shape, Paint()..color = _accent)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: rect.center, width: 2, height: 8),
          const Radius.circular(1),
        ),
        Paint()..color = colors.onPrimary.withValues(alpha: 0.7),
      );
  }

  Rect _lifted(Rect rect, {required bool isStart}) => Rect.fromLTRB(
    rect.left - (isStart ? 3 : 0),
    rect.top - 2,
    rect.right + (isStart ? 0 : 3),
    rect.bottom + 3,
  );

  void _paintEdgeLine(double x, {required bool isStart}) {
    canvas.drawRect(
      Rect.fromLTRB(
        x - (isStart ? 1.5 : 0),
        layout.braceTop,
        x + (isStart ? 0 : 1.5),
        layout.trackBottom,
      ),
      Paint()..color = _accent,
    );
  }
}
