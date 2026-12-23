import 'package:flutter/painting.dart';

typedef _TextKey = (String, TextStyle, TextScaler, double);

class TextPainterCache {
  static const _maxEntries = 300;

  final Map<_TextKey, TextPainter> _painters = {};

  TextPainter layout(
    String text,
    TextStyle style,
    TextScaler scaler, {
    required double maxWidth,
  }) {
    final width = maxWidth.isFinite ? maxWidth.roundToDouble() : maxWidth;
    final key = (text, style, scaler, width);
    final cached = _painters[key];
    if (cached != null) return cached;
    if (_painters.length >= _maxEntries) clear();
    return _painters[key] = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width);
  }

  void clear() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}
