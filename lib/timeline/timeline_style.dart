import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'text_painter_cache.dart';

class TimelineStyle {
  const TimelineStyle({
    required this.theme,
    required this.textScaler,
    required this.l10n,
    required this.texts,
  });

  static const chordFontSize = 30.0;
  static const soundingFontSize = 36.0;
  static const startTimeFontSize = 15.0;
  static const smallestShrink = 0.65;

  final ThemeData theme;
  final TextScaler textScaler;
  final AppLocalizations l10n;
  final TextPainterCache texts;

  ColorScheme get colors => theme.colorScheme;
  Color get lineColor =>
      Color.lerp(colors.outlineVariant, colors.outline, 0.35)!;
  Color get mutedColor =>
      Color.lerp(colors.surface, colors.onSurfaceVariant, 0.78)!;
  Color get nowColor => Color.lerp(
    colors.onSurface,
    colors.brightness == Brightness.dark ? Colors.white : Colors.black,
    0.7,
  )!;
  Color get soundingColor =>
      Color.lerp(colors.surface, colors.primaryContainer, 0.4)!;
  Color get soundingPlayedColor =>
      Color.lerp(colors.primaryContainer, colors.primary, 0.12)!;
  Color loopColor(double strength) =>
      Color.lerp(colors.surface, colors.primary, strength)!;

  TextStyle _text(double size, FontWeight weight) =>
      (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0,
      );

  TextStyle get chordStyle => _text(chordFontSize, FontWeight.w600);
  TextStyle get continuedChordStyle => _text(chordFontSize, FontWeight.w400);
  TextStyle get soundingChordStyle => _text(soundingFontSize, FontWeight.w700);
  TextStyle get hintStyle => _text(15, FontWeight.w400);
  TextStyle signStyle({required bool isHandle}) =>
      _text(16, isHandle ? FontWeight.w700 : FontWeight.w500);
  TextStyle startTimeStyle({required bool isCurrent}) =>
      _time(startTimeFontSize, isCurrent ? FontWeight.w700 : FontWeight.w400);
  TextStyle get currentTimeStyle => _time(15, FontWeight.w700);
  TextStyle get formerTimeStyle => _time(14, FontWeight.w400);
  TextStyle get draggedNameStyle => _text(17, FontWeight.w700);
  TextStyle get draggedTimeStyle => _time(16, FontWeight.w500);

  TextStyle _time(double size, FontWeight weight) => _text(
    size,
    weight,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  double measureSign(String label, {required bool isHandle}) =>
      layout(label, signStyle(isHandle: isHandle), colors.onSurface).width;

  TextPainter layout(
    String text,
    TextStyle textStyle,
    Color color, {
    double maxWidth = double.infinity,
  }) => texts.layout(
    text,
    textStyle.copyWith(color: color),
    textScaler,
    maxWidth: maxWidth,
  );

  void paintText(
    Canvas canvas,
    String text,
    TextStyle textStyle,
    Color color,
    Offset baseline, {
    double alignment = 0,
    double scale = 1,
    double maxWidth = double.infinity,
  }) {
    final painter = layout(text, textStyle, color);
    final fitted = math.min(scale, maxWidth / painter.width);
    if (fitted < scale * smallestShrink) return;
    canvas
      ..save()
      ..translate(baseline.dx, baseline.dy)
      ..scale(fitted);
    painter.paintAtBaseline(canvas, Offset(-painter.width * alignment, 0));
    canvas.restore();
  }

  void paintTappableHint(
    Canvas canvas,
    Offset start,
    double width, {
    required double opacity,
  }) {
    if (opacity == 0) return;
    final paint = Paint()..color = mutedColor.withValues(alpha: opacity);
    for (var x = 1.5; x < width; x += 5) {
      canvas.drawCircle(start.translate(x, 0), 1.2, paint);
    }
  }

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

extension BaselinePainting on TextPainter {
  void paintAtBaseline(Canvas canvas, Offset baseline) => paint(
    canvas,
    baseline.translate(
      0,
      -computeDistanceToActualBaseline(TextBaseline.alphabetic),
    ),
  );
}
