import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'bar_colors.dart';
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

class TransportGroup extends StatelessWidget {
  const TransportGroup({
    super.key,
    required this.controller,
    this.isNarrow = false,
  });

  static const width = 204.0;
  static const height = PlayButton.size;
  static const _narrowWidth = 184.0;

  final PracticeController controller;
  final bool isNarrow;

  @override
  Widget build(BuildContext context) => Material(
    color: BarColors.of(context).transport,
    shape: const StadiumBorder(),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: isNarrow ? _narrowWidth : width,
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: SkipButton(controller: controller, forward: false)),
          PlayButton(controller: controller),
          Expanded(child: SkipButton(controller: controller, forward: true)),
        ],
      ),
    ),
  );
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
    final colors = BarColors.of(context);
    final seconds = PracticeController.skipStep.inSeconds;
    final usable = !controller.isLoading;
    final skip = forward ? controller.skipForward : controller.skipBack;
    return Tooltip(
      message: forward
          ? l10n.practiceSkipForward(seconds)
          : l10n.practiceSkipBack(seconds),
      child: Semantics(
        button: true,
        enabled: usable,
        child: InkWell(
          onTap: usable ? skip : null,
          child: ExcludeSemantics(
            child: _IconOverLabel(
              icon: Icon(
                forward ? Icons.forward_5_rounded : Icons.replay_5_rounded,
                size: 32,
              ),
              label: forward
                  ? l10n.practiceSkipForwardShort(seconds)
                  : l10n.practiceSkipBackShort(seconds),
              labelStyle: const TextStyle(fontSize: 14),
              color: usable ? colors.text : colors.disabledText,
            ),
          ),
        ),
      ),
    );
  }
}

class PlaceButton extends StatelessWidget {
  const PlaceButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  static const width = 88.0;
  static const comfortableWidth = 60.0;

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return SizedBox(
      height: TransportGroup.height,
      child: Material(
        color: colors.tile,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          child: InkWell(
            onTap: onPressed,
            child: _IconOverLabel(
              icon: icon,
              label: label,
              labelStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              color: onPressed == null ? colors.disabledText : colors.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _IconOverLabel extends StatelessWidget {
  const _IconOverLabel({
    required this.icon,
    required this.label,
    required this.labelStyle,
    required this.color,
  });

  final Widget icon;
  final String label;
  final TextStyle labelStyle;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: IconTheme(
        data: IconThemeData(color: color, size: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: labelStyle.copyWith(color: color, letterSpacing: 0),
            ),
          ],
        ),
      ),
    ),
  );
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

  static const _narrowScreen = 360.0;

  final Widget icon;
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
        fixedSize: Size(
          MediaQuery.sizeOf(context).width < _narrowScreen ? 48 : 56,
          52,
        ),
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
            IconTheme.merge(data: const IconThemeData(size: 24), child: icon),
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
  Widget build(BuildContext context) => PlaceButton(
    icon: const Icon(Icons.bookmark_add_outlined),
    label: AppLocalizations.of(context).practiceMarker,
    onPressed: actions.controller.isLoading ? null : actions.addMarker,
  );
}

class AddChordButton extends StatelessWidget {
  const AddChordButton({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => PlaceButton(
    icon: const Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(Icons.music_note_rounded),
        Positioned(left: 21, top: -1, child: Icon(Icons.add_rounded, size: 15)),
      ],
    ),
    label: AppLocalizations.of(context).practiceChord,
    onPressed: actions.controller.isLoading ? null : actions.addChord,
  );
}

class MarkerPill extends StatelessWidget {
  const MarkerPill({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => _ListAwarePill(
    actions: actions,
    list: PlaceList.markers,
    builder: (context, isOpen) {
      final l10n = AppLocalizations.of(context);
      final controller = actions.controller;
      final marker = controller.selectedMarker;
      final markers = controller.markers;
      return SplitPill(
        icon: Icons.bookmark,
        caption: l10n.practiceReturnTo,
        text: marker == null
            ? l10n.practiceSongStart
            : markerTitle(l10n, marker, markers),
        detail: formatTime(l10n, marker?.position ?? Duration.zero),
        keepsDetail: marker != null && marker.name == null,
        semanticsLabel: l10n.practiceReturnToMarker(
          marker == null
              ? l10n.practiceSongStart
              : markerLabel(l10n, marker, markers),
        ),
        onPressed: controller.isLoading
            ? null
            : marker == null
            ? controller.returnToSongStart
            : controller.returnToSelectedMarker,
        menuIcon: isOpen ? Icons.expand_more : Icons.expand_less,
        menuTooltip: l10n.practiceMarkerMenu,
        isMenuOpen: isOpen,
        onMenu: controller.isLoading ? null : actions.openMarkers,
      );
    },
  );
}

class LoopPill extends StatelessWidget {
  const LoopPill({super.key, required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => _ListAwarePill(
    actions: actions,
    list: PlaceList.loops,
    builder: (context, isOpen) {
      final l10n = AppLocalizations.of(context);
      final pendingStart = actions.controller.pendingLoopStart;
      return pendingStart == null
          ? _buildSelected(l10n, isOpen: isOpen)
          : _buildPending(l10n, pendingStart);
    },
  );

  Widget _buildPending(AppLocalizations l10n, Duration start) {
    final caption = l10n.practiceLoopStartAt(formatTime(l10n, start));
    return SplitPill(
      icon: Icons.repeat_rounded,
      caption: caption,
      text: l10n.practiceLoopSetB,
      semanticsLabel: '$caption, ${l10n.practiceLoopSetB}',
      state: PillState.waiting,
      onPressed: actions.controller.tapLoopPoint,
      menuIcon: Icons.close,
      menuTooltip: l10n.practiceLoopCancel,
      onMenu: actions.controller.cancelLoopStart,
    );
  }

  Widget _buildSelected(AppLocalizations l10n, {required bool isOpen}) {
    final controller = actions.controller;
    final loop = controller.selectedLoop;
    final isOn = controller.activeLoop != null;
    final usable = !controller.isLoading;
    final caption = loop == null
        ? l10n.practiceLoop
        : loop.isTooShort
        ? l10n.practiceLoopTooShort
        : isOn
        ? l10n.practiceLoopOn
        : l10n.practiceLoopIsOff;
    final text = loop == null ? l10n.practiceLoopSetA : loopLabel(l10n, loop);
    return SplitPill(
      icon: Icons.repeat_rounded,
      caption: caption,
      text: text,
      semanticsLabel: '$caption, $text',
      state: isOn ? PillState.active : PillState.quiet,
      toggled: loop == null ? null : isOn,
      onPressed: !usable
          ? null
          : loop == null
          ? controller.tapLoopPoint
          : controller.toggleSelectedLoop,
      menuIcon: isOpen ? Icons.expand_more : Icons.expand_less,
      menuTooltip: l10n.practiceLoopMenu,
      isMenuOpen: isOpen,
      onMenu: usable ? actions.openLoops : null,
    );
  }
}

class _ListAwarePill extends StatelessWidget {
  const _ListAwarePill({
    required this.actions,
    required this.list,
    required this.builder,
  });

  final PracticeActions actions;
  final PlaceList list;
  final Widget Function(BuildContext context, bool isOpen) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: actions.openList,
    builder: (context, open, _) =>
        builder(context, open == list && actions.popups.isOpen),
  );
}
