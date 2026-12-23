import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'timeline_formats.dart';
import 'timeline_painters.dart';

class DragBubblePainter extends CustomPainter {
  DragBubblePainter({required this.timeline, required this.time})
    : super(repaint: timeline.view);

  final TimelinePainter timeline;
  final Duration time;

  static const _distance = 22.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 9, vertical: 4);

  @override
  void paint(Canvas canvas, Size size) {
    final anchor = timeline.draggedAnchor;
    if (anchor == null) return;
    final style = timeline.style;
    final colors = style.theme.colorScheme;
    final text = style.texts.layout(
      formatPreciseTime(style.l10n, time, 2),
      (style.theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
        color: colors.onInverseSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      style.textScaler,
      maxWidth: double.infinity,
    );
    final bubble = _padding.inflateSize(text.size);
    final left = math.max(
      4.0,
      math.min(anchor.dx - bubble.width / 2, size.width - bubble.width - 4),
    );
    final top = math.max(2.0, anchor.dy - _distance - bubble.height);
    final shape = RRect.fromRectAndRadius(
      Offset(left, top) & bubble,
      const Radius.circular(8),
    );
    canvas
      ..drawShadow(Path()..addRRect(shape), colors.shadow, 4, false)
      ..drawRRect(shape, Paint()..color = colors.inverseSurface);
    text.paint(canvas, Offset(left + _padding.left, top + _padding.top));
  }

  @override
  bool shouldRepaint(DragBubblePainter old) => true;
}
