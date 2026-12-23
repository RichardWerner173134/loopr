import 'package:material_ui/material_ui.dart';

import 'marker_flags.dart';
import 'timeline_geometry.dart';
import 'timeline_style.dart';

class MarkerFlagPainter {
  MarkerFlagPainter({
    required this.canvas,
    required this.scene,
    required this.dragged,
    required this.style,
  });

  final Canvas canvas;
  final TimelineScene scene;
  final TimelineTarget? dragged;
  final TimelineStyle style;

  static const _outerRadius = Radius.circular(7);
  static const _anchorRadius = Radius.circular(1.5);
  static const _liftScale = 1.15;

  late final ColorScheme _colors = style.theme.colorScheme;

  Iterable<MarkerFlag> get _visibleFlags => scene.flags.where(
    (flag) => flag.right >= 0 && flag.left <= scene.viewport.width,
  );

  bool _isLifted(MarkerFlag flag) => switch (dragged) {
    MarkerTarget(:final marker) => isSameMarker(marker, flag.marker),
    _ => false,
  };

  void paintLines() {
    for (final flag in _visibleFlags) {
      final isBound = scene.isBoundToLoop(flag.marker);
      final isStrong = isBound || _isLifted(flag);
      final halfWidth = isStrong ? 0.75 : 0.5;
      final center = flag.x + (flag.hangsLeft ? -halfWidth : halfWidth);
      canvas.drawRect(
        Rect.fromLTRB(
          center - halfWidth,
          flag.centerY,
          center + halfWidth,
          isBound ? scene.layout.trackTop : scene.layout.trackBottom,
        ),
        Paint()
          ..color = isBound
              ? _colors.primary
              : _colors.secondary.withValues(alpha: isStrong ? 1 : 0.55),
      );
    }
  }

  void paintFlags() {
    MarkerFlag? lifted;
    for (final flag in _visibleFlags) {
      if (_isLifted(flag)) {
        lifted = flag;
      } else {
        _paintFlag(flag);
      }
    }
    if (lifted != null) _paintLifted(lifted);
  }

  void _paintLifted(MarkerFlag flag) {
    canvas
      ..save()
      ..translate(flag.x, flag.bottom)
      ..scale(_liftScale)
      ..translate(-flag.x, -flag.bottom)
      ..drawShadow(Path()..addRRect(_shapeOf(flag)), _colors.shadow, 6, false);
    _paintFlag(flag);
    canvas.restore();
  }

  RRect _shapeOf(MarkerFlag flag) {
    final outer = flag.isDot ? Radius.circular(flag.height / 2) : _outerRadius;
    return RRect.fromRectAndCorners(
      flag.rect,
      topLeft: outer,
      topRight: outer,
      bottomLeft: flag.hangsLeft ? outer : _anchorRadius,
      bottomRight: flag.hangsLeft ? _anchorRadius : outer,
    );
  }

  ({Color fill, Color text}) _colorsOf(MarkerFlag flag) {
    if (scene.isBoundToLoop(flag.marker)) {
      return (fill: _colors.primary, text: _colors.onPrimary);
    }
    if (_isLifted(flag)) {
      return (fill: _colors.secondary, text: _colors.onSecondary);
    }
    return (fill: style.markerFill, text: _colors.onSurface);
  }

  void _paintFlag(MarkerFlag flag) {
    final colors = _colorsOf(flag);
    canvas.drawRRect(_shapeOf(flag), Paint()..color = colors.fill);
    if (flag.isDot) return;
    final text = style.layoutMarkerLabel(
      flag.label,
      colors.text,
      maxWidth: flag.width - (flag.isCompact ? 4 : 10),
    );
    text.paint(
      canvas,
      Offset(
        flag.left + (flag.width - text.width) / 2,
        flag.centerY - text.height / 2,
      ),
    );
  }
}
