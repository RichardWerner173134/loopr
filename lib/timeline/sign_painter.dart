import 'package:material_ui/material_ui.dart';

import 'bookmark_shape.dart';
import 'row_layout.dart';
import 'row_signs.dart';
import 'timeline_style.dart';

class SignPainter {
  const SignPainter({
    required this.canvas,
    required this.layout,
    required this.style,
    this.loopStrength = 1,
  });

  final Canvas canvas;
  final RowLayout layout;
  final TimelineStyle style;
  final double loopStrength;

  Color get _loopColor => style.loopColor(loopStrength);

  void paint(RowSign sign) {
    if (sign.isHandle) {
      paintHandle(sign.symbol, edgeX: sign.x, isBound: sign.marker != null);
    } else {
      canvas.drawPath(
        bookmarkHangingFrom(sign.symbol.topCenter),
        Paint()..color = style.colors.onSurface,
      );
    }
    _paintLabel(sign);
  }

  void _paintLabel(RowSign sign) {
    if (sign.label.isEmpty) return;
    style
        .layout(
          sign.label,
          style.signStyle(isHandle: sign.isHandle),
          sign.isHandle ? _loopColor : style.colors.onSurface,
          maxWidth: sign.labelWidth + 0.5,
        )
        .paintAtBaseline(
          canvas,
          Offset(
            sign.labelLeft,
            sign.isHandle
                ? layout.handleLabelBaseline
                : layout.markerLabelBaseline,
          ),
        );
  }

  void paintRail(double left, double right) {
    if (right <= left) return;
    canvas.drawRect(
      Rect.fromLTRB(
        left,
        layout.railTop,
        right,
        layout.railTop + RowLayout.railThickness,
      ),
      Paint()..color = _loopColor,
    );
  }

  void paintHandle(
    Rect symbol, {
    required double edgeX,
    required bool isBound,
  }) {
    canvas.drawRRect(
      dropShape(symbol, edgeX: edgeX),
      Paint()..color = _loopColor,
    );
    paintSignIcon(
      canvas,
      symbol.center,
      style.colors.onPrimary,
      isBookmark: isBound,
    );
  }
}

RRect dropShape(Rect symbol, {required double edgeX}) {
  final round = Radius.circular(symbol.width / 2);
  final pointsLeft = (edgeX - symbol.left).abs() < 1;
  return RRect.fromRectAndCorners(
    symbol,
    topLeft: pointsLeft ? Radius.zero : round,
    topRight: pointsLeft ? round : Radius.zero,
    bottomLeft: round,
    bottomRight: round,
  );
}

void paintSignIcon(
  Canvas canvas,
  Offset center,
  Color color, {
  required bool isBookmark,
}) {
  if (isBookmark) {
    canvas.drawPath(
      bookmarkHangingFrom(center.translate(0, -bookmarkSize.height / 2)),
      Paint()..color = color,
    );
    return;
  }
  final arrows = Path()
    ..moveTo(center.dx - 3, center.dy - 4)
    ..relativeLineTo(-4, 4)
    ..relativeLineTo(4, 4)
    ..moveTo(center.dx + 3, center.dy - 4)
    ..relativeLineTo(4, 4)
    ..relativeLineTo(-4, 4);
  canvas.drawPath(
    arrows,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}
