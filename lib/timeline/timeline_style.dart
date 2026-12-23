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

  final ThemeData theme;
  final TextScaler textScaler;
  final AppLocalizations l10n;
  final TextPainterCache texts;

  Color get markerFill => Color.alphaBlend(
    theme.colorScheme.secondary.withValues(alpha: 0.26),
    theme.colorScheme.surfaceContainerHigh,
  );

  double measureMarkerLabel(String label) =>
      layoutMarkerLabel(label, theme.colorScheme.onSurface).width;

  TextPainter layoutMarkerLabel(
    String label,
    Color color, {
    double maxWidth = double.infinity,
  }) => texts.layout(
    label,
    (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
      color: color,
      letterSpacing: 0.1,
    ),
    textScaler,
    maxWidth: maxWidth,
  );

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
