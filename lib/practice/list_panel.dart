import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'bar_colors.dart';

enum PanelSide { left, right }

const _entryHeight = 56.0;

Future<void> showListPanel(
  BuildContext context, {
  required PanelSide side,
  required Widget child,
}) => Navigator.of(context).push(_ListPanelRoute(side: side, child: child));

class _ListPanelRoute extends PopupRoute<void> {
  _ListPanelRoute({required this.side, required this.child});

  final PanelSide side;
  final Widget child;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 150);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => SafeArea(
    top: false,
    child: ListPanel(side: side, child: child),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: animation.drive(
        Tween(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOut)),
      ),
      child: child,
    ),
  );
}

class ListPanel extends StatelessWidget {
  const ListPanel({super.key, required this.side, required this.child});

  static const _width = 304.0;

  final PanelSide side;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return Align(
      alignment: switch (side) {
        PanelSide.left => Alignment.bottomLeft,
        PanelSide.right => Alignment.bottomRight,
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _width),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Material(
              color: colors.panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: colors.panelBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(6),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PanelEntry extends StatelessWidget {
  const PanelEntry({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
    this.note,
    this.isSelected,
    this.onMore,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final String? note;
  final bool? isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = BarColors.of(context);
    final selected = isSelected ?? false;
    final onMore = this.onMore;
    return Material(
      color: selected ? colors.opened : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                button: true,
                selected: isSelected,
                child: InkWell(
                  onTap: onTap,
                  child: _buildContent(colors, selected: selected),
                ),
              ),
            ),
          ),
          if (onMore != null)
            IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              color: colors.text,
              tooltip: l10n.practiceEditItem(label),
              onPressed: onMore,
              icon: const Icon(Icons.more_vert),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(BarColors colors, {required bool selected}) {
    final textColor = onTap == null
        ? colors.disabledText
        : selected
        ? colors.accentText
        : colors.text;
    final note = this.note;
    final detail = this.detail;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _entryHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 4, 4, 4),
        child: Row(
          children: [
            Icon(
              icon,
              size: 24,
              color: onTap == null
                  ? colors.disabledText
                  : selected
                  ? colors.accent
                  : colors.text,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.2,
                      letterSpacing: 0,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                  if (note != null)
                    Text(
                      note,
                      style: TextStyle(fontSize: 14, color: colors.mutedText),
                    ),
                ],
              ),
            ),
            if (detail != null) ...[
              const SizedBox(width: 8),
              Text(
                detail,
                style: TextStyle(
                  fontSize: 17,
                  letterSpacing: 0,
                  color: textColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
