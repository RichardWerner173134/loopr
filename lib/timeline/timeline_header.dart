import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'sheet_timeline_controller.dart';
import 'timeline_formats.dart';
import 'timeline_geometry.dart';
import 'value_selector.dart';

class TimelineZoomButton extends StatelessWidget {
  const TimelineZoomButton({super.key, required this.controller});

  final SheetTimelineController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final isZoomedIn = controller.isZoomedIn;
      return IconButton(
        constraints: const BoxConstraints.tightFor(
          width: minTouchTarget,
          height: minTouchTarget,
        ),
        tooltip: isZoomedIn ? l10n.timelineWholeSong : l10n.timelineZoomIn,
        onPressed: controller.canZoom ? controller.toggleZoom : null,
        icon: Icon(isZoomedIn ? Icons.zoom_out : Icons.zoom_in),
      );
    },
  );
}

TextStyle _positionStyle(BuildContext context, Color color) =>
    (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

class TimelinePositionLabel extends StatelessWidget {
  const TimelinePositionLabel({
    super.key,
    required this.controller,
    required this.duration,
    required this.position,
    required this.onSeek,
  });

  final SheetTimelineController controller;
  final Duration duration;
  final ValueListenable<Duration> position;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => switch (controller.draggedTime) {
      final time? => _DraggedTimeLabel(time),
      null => _PositionLabel(
        duration: duration,
        position: position,
        onSeek: onSeek,
      ),
    },
  );
}

class _DraggedTimeLabel extends StatelessWidget {
  const _DraggedTimeLabel(this.time);

  final Duration time;

  @override
  Widget build(BuildContext context) => Text(
    formatPreciseTime(AppLocalizations.of(context), time, 2),
    style: _positionStyle(context, Theme.of(context).colorScheme.primary),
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
      final colors = Theme.of(context).colorScheme;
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
        child: Text.rich(
          TextSpan(
            text: formatTime(now),
            style: _positionStyle(context, colors.onSurface),
            children: [
              TextSpan(
                text: l10n.timelineTotalDuration(total),
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
