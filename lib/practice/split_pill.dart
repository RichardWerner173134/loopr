import 'dart:math';

import 'package:material_ui/material_ui.dart';

class SplitPill extends StatelessWidget {
  const SplitPill({
    super.key,
    required this.icon,
    required this.caption,
    required this.text,
    required this.onPressed,
    required this.menuIcon,
    required this.menuTooltip,
    required this.onMenu,
    this.semanticsLabel,
    this.highlighted = false,
    this.toggled,
  });

  static const _minWidthWithIcon = 150.0;

  static double heightFor(BuildContext context) =>
      max(52, MediaQuery.textScalerOf(context).scale(38) + 12);

  final IconData icon;
  final String caption;
  final String text;
  final String? semanticsLabel;
  final bool highlighted;
  final bool? toggled;
  final VoidCallback? onPressed;
  final IconData menuIcon;
  final String menuTooltip;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = highlighted
        ? colors.onPrimaryContainer
        : onPressed == null
        ? colors.onSurface.withValues(alpha: 0.38)
        : colors.onSurface;
    return SizedBox(
      height: heightFor(context),
      child: Material(
        color: highlighted
            ? colors.primaryContainer
            : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildMain(context, foreground)),
            IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              color: highlighted ? foreground : colors.onSurfaceVariant,
              tooltip: menuTooltip,
              onPressed: onMenu,
              icon: Icon(menuIcon),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMain(BuildContext context, Color foreground) => Semantics(
    button: true,
    enabled: onPressed != null,
    toggled: toggled,
    label: semanticsLabel ?? '$caption, $text',
    onTap: onPressed,
    excludeSemantics: true,
    child: InkWell(
      onTap: onPressed,
      child: LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              if (constraints.maxWidth + 48 >= _minWidthWithIcon) ...[
                Icon(icon, size: 22, color: foreground),
                const SizedBox(width: 10),
              ],
              Expanded(child: _buildTexts(context, foreground)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildTexts(BuildContext context, Color foreground) {
    final styles = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ShrinkingText(
          caption,
          style: styles.labelSmall?.copyWith(
            color: foreground.withValues(alpha: foreground.a * 0.75),
          ),
        ),
        _ShrinkingText(
          text,
          style: styles.labelLarge?.copyWith(color: foreground),
        ),
      ],
    );
  }
}

class _ShrinkingText extends StatelessWidget {
  const _ShrinkingText(this.text, {required this.style});

  static const _maxShrinkFactor = 1.6;

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: constraints.maxWidth * _maxShrinkFactor,
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    ),
  );
}
