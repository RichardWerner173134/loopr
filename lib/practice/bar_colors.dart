import 'package:material_ui/material_ui.dart';

class BarColors {
  BarColors.of(BuildContext context) : _scheme = Theme.of(context).colorScheme;

  final ColorScheme _scheme;

  Color get line => _scheme.surfaceContainerHighest;
  Color get tile => _scheme.surfaceContainerHigh;
  Color get transport => _scheme.surfaceContainerHighest;
  Color get pill =>
      _between(_scheme.surfaceContainer, _scheme.surfaceContainerHigh);
  Color get opened => _scheme.outlineVariant;
  Color get active => _scheme.primaryFixed;
  Color get openedOnActive =>
      _between(_scheme.primaryFixed, _scheme.primaryFixedDim, 0.8);
  Color get panel =>
      _between(_scheme.surfaceContainerHigh, _scheme.surfaceContainerHighest);
  Color get panelBorder =>
      _between(_scheme.outlineVariant, _scheme.outline, 0.4);

  Color get text => _scheme.onSurface;
  Color get mutedText => _between(_scheme.outline, _scheme.onSurfaceVariant);
  Color get disabledText => _scheme.onSurface.withValues(alpha: 0.38);
  Color get textOnActive => _scheme.onPrimaryFixed;
  Color get mutedTextOnActive => _scheme.onPrimaryFixedVariant;
  Color get accent => _scheme.primary;
  Color get artist =>
      _between(_scheme.primaryFixedDim, _scheme.onSurfaceVariant, 0.35);
  Color get accentText => _scheme.primaryFixed;

  static Color _between(Color from, Color to, [double share = 0.5]) =>
      Color.lerp(from, to, share)!;
}
