import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../player/player_port.dart';
import 'practice_controller.dart';

class PracticeControls extends StatelessWidget {
  const PracticeControls({
    super.key,
    required this.controller,
    required this.singleRow,
    required this.onSpeed,
    required this.onLoop,
    required this.onMarker,
    required this.onChord,
  });

  static const singleRowMinWidth = 440.0;
  static const _rowGap = 8.0;
  static const _verticalPadding = 8.0;

  static double heightFor({required bool singleRow}) =>
      2 * _verticalPadding +
      _Transport.heightFor(compact: singleRow) +
      (singleRow ? 0 : _rowGap + _ToolButton.height);

  final PracticeController controller;
  final bool singleRow;
  final VoidCallback onSpeed;
  final VoidCallback onLoop;
  final VoidCallback onMarker;
  final VoidCallback onChord;

  @override
  Widget build(BuildContext context) {
    final transport = _Transport(controller: controller, compact: singleRow);
    final tools = Row(children: _buildTools(context));
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: _verticalPadding,
      ),
      child: singleRow
          ? Row(
              children: [
                transport,
                const SizedBox(width: _rowGap),
                Expanded(child: tools),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                transport,
                const SizedBox(height: _rowGap),
                tools,
              ],
            ),
    );
  }

  List<Widget> _buildTools(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snapshot = controller.snapshot;
    final enabled = !controller.isLoading;
    final loopEngaged =
        controller.pendingLoopStart != null || controller.activeLoop != null;
    return [
      _ToolButton(
        icon: Icons.speed,
        label: l10n.practiceSpeedValue(snapshot.speed),
        tooltip: l10n.practiceSpeed,
        highlighted: snapshot.speed != 1.0,
        onPressed: enabled && snapshot.availableSpeeds.length > 1
            ? onSpeed
            : null,
      ),
      _ToolButton(
        icon: controller.activeLoop == null ? Icons.repeat : Icons.repeat_on,
        label: _loopLabel(l10n),
        highlighted: loopEngaged,
        onPressed: enabled ? onLoop : null,
      ),
      _ToolButton(
        icon: Icons.bookmark_add_outlined,
        label: l10n.practiceMarker,
        onPressed: enabled ? onMarker : null,
      ),
      _ToolButton(
        icon: Icons.music_note,
        label: l10n.practiceChord,
        onPressed: enabled ? onChord : null,
      ),
    ];
  }

  String _loopLabel(AppLocalizations l10n) {
    if (controller.pendingLoopStart != null) return l10n.practiceLoopSetEnd;
    if (controller.activeLoop != null) return l10n.practiceLoopOff;
    return l10n.practiceLoopSetStart;
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.controller, required this.compact});

  static double heightFor({required bool compact}) => compact ? 72 : 80;

  final PracticeController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final seconds = PracticeController.skipStep.inSeconds;
    final enabled = !controller.isLoading;
    final skipSize = compact ? 56.0 : 64.0;
    final gap = SizedBox(width: compact ? 4 : 8);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SkipButton(
          size: skipSize,
          icon: Icons.replay_5,
          tooltip: l10n.practiceSkipBack(seconds),
          onPressed: enabled ? controller.skipBack : null,
        ),
        gap,
        _PlayButton(
          controller: controller,
          size: heightFor(compact: compact),
        ),
        gap,
        _SkipButton(
          size: skipSize,
          icon: Icons.forward_5,
          tooltip: l10n.practiceSkipForward(seconds),
          onPressed: enabled ? controller.skipForward : null,
        ),
      ],
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.controller, required this.size});

  final double size;
  final PracticeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final playing = controller.isPlaying;
    return IconButton.filled(
      style: IconButton.styleFrom(fixedSize: Size.square(size)),
      iconSize: 48,
      tooltip: playing ? l10n.practicePause : l10n.practicePlay,
      onPressed: controller.snapshot.status == PlayerStatus.loading
          ? null
          : controller.togglePlay,
      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({
    required this.size,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final double size;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    style: IconButton.styleFrom(fixedSize: Size.square(size)),
    iconSize: 36,
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.highlighted = false,
  });

  static const height = 64.0;

  final IconData icon;
  final String label;
  final String? tooltip;
  final bool highlighted;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(56, height),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 28), Text(label, maxLines: 1)],
      ),
    );
    final button = highlighted
        ? FilledButton(style: style, onPressed: onPressed, child: content)
        : FilledButton.tonal(
            style: style,
            onPressed: onPressed,
            child: content,
          );
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          height: height,
          child: tooltip == null
              ? button
              : Tooltip(message: tooltip, child: button),
        ),
      ),
    );
  }
}
