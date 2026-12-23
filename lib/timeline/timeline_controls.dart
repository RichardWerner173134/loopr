import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'timeline_geometry.dart';
import 'timeline_painters.dart';
import 'timeline_scroller.dart';
import 'value_selector.dart';

class TimelineControls extends StatelessWidget {
  const TimelineControls({
    super.key,
    required this.scroller,
    required this.duration,
    required this.position,
    required this.isPlaying,
    required this.draggedTime,
    required this.onSeek,
  });

  final TimelineScroller scroller;
  final Duration duration;
  final ValueListenable<Duration> position;
  final bool isPlaying;
  final Duration? draggedTime;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: scroller.isAttached,
    builder: (context, isAttached, _) => ValueSelector(
      listenable: scroller.viewport,
      selector: (viewport) => (viewport.isWhole, viewport.canZoomIn),
      builder: (context, zoom) {
        final (isWhole, canZoomIn) = zoom;
        return _buildRow(
          context,
          isWhole: isWhole,
          canZoomIn: canZoomIn,
          isAway: isPlaying && !isAttached && !isWhole,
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
    final dragged = draggedTime;
    return Row(
      children: [
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: dragged != null
                  ? _DraggedTimeLabel(dragged)
                  : _PositionLabel(
                      duration: duration,
                      position: position,
                      onSeek: onSeek,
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

class _DraggedTimeLabel extends StatelessWidget {
  const _DraggedTimeLabel(this.time);

  final Duration time;

  @override
  Widget build(BuildContext context) => Text(
    formatPreciseTime(AppLocalizations.of(context), time, 2),
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Theme.of(context).colorScheme.primary),
  );
}

class _PositionLabel extends StatelessWidget {
  const _PositionLabel({
    required this.duration,
    required this.position,
    required this.onSeek,
  });

  final Duration duration;
  final ValueListenable<Duration> position;
  final ValueChanged<Duration> onSeek;

  static const _accessibleSeekStep = Duration(seconds: 5);

  Duration _clamped(Duration time) => clampTime(time, duration);
  void _seekBy(Duration delta) => onSeek(_clamped(position.value + delta));

  @override
  Widget build(BuildContext context) => ValueSelector<Duration, int>(
    listenable: position,
    selector: (position) => _clamped(position).inSeconds,
    builder: (context, seconds) {
      final l10n = AppLocalizations.of(context);
      final now = Duration(seconds: seconds);
      final total = formatTime(duration);
      return Semantics(
        slider: true,
        label: l10n.timelinePositionLabel,
        value: l10n.timelinePositionValue(formatTime(now), total),
        increasedValue: formatTime(_clamped(now + _accessibleSeekStep)),
        decreasedValue: formatTime(_clamped(now - _accessibleSeekStep)),
        onIncrease: () => _seekBy(_accessibleSeekStep),
        onDecrease: () => _seekBy(-_accessibleSeekStep),
        excludeSemantics: true,
        child: Text(
          l10n.timelinePosition(formatTime(now), total),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    },
  );
}
