import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'sheet_scroller.dart';
import 'sheet_timeline_controller.dart';
import 'timeline_geometry.dart';
import 'timeline_header.dart';
import 'timeline_input.dart';
import 'value_selector.dart';

class TimelineControls extends StatelessWidget {
  const TimelineControls({
    super.key,
    required this.scroller,
    required this.controller,
    required this.data,
  });

  static const height = 48.0;

  final SheetScroller scroller;
  final SheetTimelineController controller;
  final TimelineInput data;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: scroller.isAttached,
    builder: (context, isAttached, _) => ValueSelector(
      listenable: scroller.view,
      selector: (view) => (view.isWhole, view.canZoomIn),
      builder: (context, zoom) {
        final (isWhole, canZoomIn) = zoom;
        return _buildRow(
          context,
          isWhole: isWhole,
          canZoomIn: canZoomIn,
          isAway: data.isPlaying && !isAttached && !isWhole,
        );
      },
    ),
  );

  Widget _buildRow(
    BuildContext context, {
    required bool isWhole,
    required bool canZoomIn,
    required bool isAway,
  }) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TimelinePositionLabel(
                controller: controller,
                duration: data.duration,
                position: data.position,
                onSeek: data.onSeek,
              ),
            ),
          ),
        ),
        if (isAway) ...[
          Expanded(
            flex: 4,
            child: _LabelledButton(
              icon: Icons.my_location,
              label: l10n.timelineReturnToPlayhead,
              isProminent: true,
              onPressed: scroller.returnToPlayhead,
            ),
          ),
          _SquareButton(
            icon: Icons.zoom_out_map,
            tooltip: l10n.timelineWholeSong,
            onPressed: scroller.showWholeSong,
          ),
        ] else if (!isWhole)
          Expanded(
            flex: 4,
            child: _LabelledButton(
              icon: Icons.zoom_out_map,
              label: l10n.timelineWholeSong,
              onPressed: scroller.showWholeSong,
            ),
          ),
        _SquareButton(
          icon: Icons.zoom_in,
          tooltip: l10n.timelineZoomIn,
          onPressed: canZoomIn ? scroller.zoomIn : null,
        ),
      ],
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    constraints: const BoxConstraints.tightFor(
      width: minTouchTarget,
      height: minTouchTarget,
    ),
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class _LabelledButton extends StatelessWidget {
  const _LabelledButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isProminent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isProminent;

  @override
  Widget build(BuildContext context) {
    const minimumSize = Size.square(minTouchTarget);
    const padding = EdgeInsets.symmetric(horizontal: 12);
    final text = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: isProminent
          ? FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: minimumSize,
                padding: padding,
              ),
              onPressed: onPressed,
              icon: Icon(icon),
              label: text,
            )
          : TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: minimumSize,
                padding: padding,
              ),
              onPressed: onPressed,
              icon: Icon(icon),
              label: text,
            ),
    );
  }
}
