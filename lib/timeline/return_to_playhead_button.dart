import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'sheet_scroller.dart';
import 'sheet_viewport.dart';
import 'timeline_geometry.dart';

class ReturnToPlayheadButton extends StatelessWidget {
  const ReturnToPlayheadButton({super.key, required this.scroller});

  final SheetScroller scroller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: scroller.offscreenPlayhead,
    builder: (context, playhead, _) => switch (playhead) {
      null => const SizedBox.shrink(),
      (:final side, :final seconds) => _ReturnPill(
        side: side,
        time: formatTime(Duration(seconds: seconds)),
        onPressed: scroller.returnToPlayhead,
      ),
    },
  );
}

class _ReturnPill extends StatelessWidget {
  const _ReturnPill({
    required this.side,
    required this.time,
    required this.onPressed,
  });

  final OffscreenSide side;
  final String time;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: colors.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        color: colors.panel,
        elevation: 4,
        shape: StadiumBorder(side: BorderSide(color: colors.panelBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(switch (side) {
                    OffscreenSide.above => Icons.arrow_upward,
                    OffscreenSide.below => Icons.arrow_downward,
                  }, color: colors.text),
                  const SizedBox(width: 8),
                  Text(
                    AppLocalizations.of(context).timelineReturnToPlayhead,
                    style: style,
                  ),
                  Container(
                    width: 2.5,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: Colors.white,
                  ),
                  Text(
                    time,
                    style: style?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
