import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'loop_edges.dart';
import 'practice_actions.dart';
import 'practice_controller.dart';
import 'practice_format.dart';
import 'split_pill.dart';

class PlayButton extends StatelessWidget {
  const PlayButton({super.key, required this.controller});

  static const size = 72.0;

  final PracticeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final playing = controller.isPlaying;
    return IconButton.filled(
      style: IconButton.styleFrom(
        fixedSize: const Size.square(size),
        minimumSize: const Size.square(size),
        padding: EdgeInsets.zero,
      ),
      iconSize: size * 0.56,
      tooltip: playing ? l10n.practicePause : l10n.practicePlay,
      onPressed: controller.isLoading ? null : controller.togglePlay,
      icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

class SkipButton extends StatelessWidget {
  const SkipButton({
    super.key,
    required this.controller,
    required this.forward,
  });

  final PracticeController controller;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final seconds = PracticeController.skipStep.inSeconds;
    final skip = forward ? controller.skipForward : controller.skipBack;
    return IconButton(
      constraints: const BoxConstraints.tightFor(width: 56, height: 56),
      iconSize: 30,
      tooltip: forward
          ? l10n.practiceSkipForward(seconds)
          : l10n.practiceSkipBack(seconds),
      onPressed: controller.isLoading ? null : skip,
      icon: Icon(forward ? Icons.forward_5_rounded : Icons.replay_5_rounded),
    );
  }
}

class QuietButton extends StatelessWidget {
  const QuietButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final bool highlighted;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final button = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: highlighted
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
        fixedSize: const Size(56, 52),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        textStyle: theme.textTheme.labelSmall,
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24),
            const SizedBox(height: 2),
            Text(label, maxLines: 1),
          ],
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

class AddMarkerButton extends StatelessWidget {
  const AddMarkerButton({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => QuietButton(
    icon: Icons.bookmark_add_outlined,
    label: AppLocalizations.of(context).practiceMarker,
    onPressed: actions.controller.isLoading ? null : actions.addMarker,
  );
}

class AddChordButton extends StatelessWidget {
  const AddChordButton({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => QuietButton(
    icon: Icons.music_note_outlined,
    label: AppLocalizations.of(context).practiceChord,
    onPressed: actions.controller.isLoading ? null : actions.addChord,
  );
}

class MarkerPill extends StatelessWidget {
  const MarkerPill({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = actions.controller;
    final marker = controller.selectedMarker;
    final label = marker == null
        ? l10n.practiceNoMarker
        : markerLabel(l10n, marker, controller.markers);
    return SplitPill(
      icon: Icons.bookmark_outlined,
      caption: l10n.practiceReturnTo,
      text: label,
      semanticsLabel: marker == null
          ? label
          : l10n.practiceReturnToMarker(label),
      onPressed: marker == null || controller.isLoading
          ? null
          : controller.returnToSelectedMarker,
      menuIcon: Icons.expand_more,
      menuTooltip: l10n.practiceMarkerMenu,
      onMenu: marker == null ? null : actions.openMarkers,
    );
  }
}

class LoopPill extends StatelessWidget {
  const LoopPill({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = actions.controller;
    final pendingStart = controller.pendingLoopStart;
    if (pendingStart != null) {
      return SplitPill(
        icon: Icons.repeat,
        caption: l10n.practiceLoopStartAt(formatTime(l10n, pendingStart)),
        text: l10n.practiceLoopSetB,
        highlighted: true,
        onPressed: controller.tapLoopPoint,
        menuIcon: Icons.close,
        menuTooltip: l10n.practiceLoopCancel,
        onMenu: controller.cancelLoopStart,
      );
    }
    final loop = controller.selectedLoop;
    final isOn = controller.activeLoop != null;
    final usable = !controller.isLoading;
    return SplitPill(
      icon: Icons.repeat,
      caption: loop == null
          ? l10n.practiceLoop
          : loop.isTooShort
          ? l10n.practiceLoopTooShort
          : isOn
          ? l10n.practiceLoopOn
          : l10n.practiceLoopIsOff,
      text: loop == null ? l10n.practiceLoopSetA : loopLabel(l10n, loop),
      highlighted: isOn,
      toggled: loop == null ? null : isOn,
      onPressed: !usable
          ? null
          : loop == null
          ? controller.tapLoopPoint
          : controller.toggleSelectedLoop,
      menuIcon: Icons.expand_more,
      menuTooltip: l10n.practiceLoopMenu,
      onMenu: usable ? actions.openLoops : null,
    );
  }
}
