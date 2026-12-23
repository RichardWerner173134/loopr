import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'bar_colors.dart';

enum PillState { quiet, waiting, active }

class SplitPill extends StatelessWidget {
  const SplitPill({
    super.key,
    required this.icon,
    required this.caption,
    required this.text,
    required this.semanticsLabel,
    required this.onPressed,
    required this.menuIcon,
    required this.menuTooltip,
    required this.onMenu,
    this.detail,
    this.keepsDetail = false,
    this.state = PillState.quiet,
    this.isMenuOpen,
    this.toggled,
  });

  static const touchMargin = 4.0;
  static const _menuWidth = 54.0;
  static const _widthForIcon = 100.0;
  static const _widthForDetail = 136.0;

  static double heightFor(double textScale) => max(48, 36 * textScale + 8);

  final IconData icon;
  final String caption;
  final String text;
  final String? detail;
  final bool keepsDetail;
  final String semanticsLabel;
  final PillState state;
  final bool? toggled;
  final VoidCallback? onPressed;
  final IconData menuIcon;
  final String menuTooltip;
  final bool? isMenuOpen;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final isOpen = isMenuOpen ?? false;
    return Stack(
      children: [
        Positioned.fill(
          top: touchMargin,
          bottom: touchMargin,
          child: Material(
            color: switch (state) {
              PillState.quiet => colors.pill,
              PillState.waiting => colors.opened,
              PillState.active => colors.active,
            },
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: InkWell(onTap: onPressed)),
                SizedBox(
                  width: _menuWidth,
                  child: Material(
                    color: !isOpen
                        ? Colors.transparent
                        : state == PillState.active
                        ? colors.openedOnActive
                        : colors.opened,
                    child: InkWell(onTap: onMenu),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildMain(colors)),
              _buildMenu(colors, isOpen: isOpen),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMain(BarColors colors) => Semantics(
    button: true,
    enabled: onPressed != null,
    toggled: toggled,
    label: semanticsLabel,
    onTap: onPressed,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onPressed,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
          return Padding(
            padding: EdgeInsets.only(
              left: width >= _widthForIcon ? 8 : 14,
              right: 4,
            ),
            child: Row(
              children: [
                if (width >= _widthForIcon) ...[
                  Icon(icon, size: 24, color: _iconColor(colors)),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: _buildTexts(
                    colors,
                    showsDetail: keepsDetail || width >= _widthForDetail,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _buildTexts(BarColors colors, {required bool showsDetail}) {
    final muted = state == PillState.active
        ? colors.mutedTextOnActive
        : colors.mutedText;
    final detail = this.detail;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 1.15,
            letterSpacing: 0,
            color: muted,
          ),
        ),
        if (detail == null || !showsDetail)
          detail == null ? _shrinking(_buildValue(colors)) : _buildValue(colors)
        else if (keepsDetail)
          _shrinking(
            _baselineRow([_buildValue(colors), _buildDetail(detail, muted)]),
          )
        else
          _baselineRow([
            Flexible(child: _buildValue(colors)),
            _buildDetail(detail, muted),
          ]),
      ],
    );
  }

  Widget _shrinking(Widget child) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: child,
  );

  Widget _baselineRow(List<Widget> children) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    spacing: 5,
    children: children,
  );

  Widget _buildDetail(String detail, Color color) => Text(
    detail,
    maxLines: 1,
    style: TextStyle(
      fontSize: 14,
      height: 1.15,
      letterSpacing: 0,
      color: color,
    ),
  );

  Widget _buildValue(BarColors colors) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 17,
      height: 1.15,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: _textColor(colors),
    ),
  );

  Widget _buildMenu(BarColors colors, {required bool isOpen}) => Semantics(
    expanded: isMenuOpen,
    child: Tooltip(
      message: menuTooltip,
      child: Semantics(
        button: true,
        enabled: onMenu != null,
        onTap: onMenu,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTap: onMenu,
          child: SizedBox(
            width: _menuWidth,
            child: Row(
              children: [
                SizedBox(
                  width: 1,
                  height: 24,
                  child: ColoredBox(
                    color: isOpen ? Colors.transparent : _mutedLine(colors),
                  ),
                ),
                Expanded(
                  child: Icon(
                    menuIcon,
                    size: 26,
                    color: onMenu == null
                        ? colors.disabledText
                        : _menuColor(colors),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Color _mutedLine(BarColors colors) => state == PillState.active
      ? colors.mutedTextOnActive.withValues(alpha: 0.5)
      : colors.panelBorder;

  Color _menuColor(BarColors colors) =>
      state == PillState.active ? colors.textOnActive : colors.text;

  Color _iconColor(BarColors colors) =>
      toggled == false ? colors.mutedText : _textColor(colors);

  Color _textColor(BarColors colors) => onPressed == null
      ? colors.disabledText
      : switch (state) {
          PillState.quiet => colors.text,
          PillState.waiting => colors.accentText,
          PillState.active => colors.textOnActive,
        };
}
