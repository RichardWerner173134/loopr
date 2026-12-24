import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../timeline/sheet_timeline.dart';
import 'practice_actions.dart';
import 'practice_buttons.dart';
import 'practice_format.dart';

class PracticeHeader extends StatelessWidget {
  const PracticeHeader({
    super.key,
    required this.actions,
    required this.onBack,
  });

  static double heightFor(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(44).clamp(52, 76);

  final PracticeActions actions;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: heightFor(context),
    child: Row(
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: AppLocalizations.of(context).practiceBack,
          onPressed: onBack,
          icon: const BackButtonIcon(),
        ),
        const SizedBox(width: 4),
        Expanded(child: _buildTitle(context)),
      ],
    ),
  );

  Widget _buildTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = actions.controller;
    final snapshot = controller.snapshot;
    final canChangeSpeed =
        !controller.isLoading && snapshot.availableSpeeds.length > 1;
    return Row(
      children: [
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (!controller.isLoading)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TimelinePositionLabel(
                        controller: actions.timeline,
                        duration: controller.duration,
                        position: controller.player.position,
                        onSeek: controller.seekByUser,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        TimelineZoomButton(controller: actions.timeline),
        QuietButton(
          icon: const _KeyIcon(),
          label: l10n.practiceKey,
          highlighted: controller.isTransposed,
          onPressed: controller.isLoading || controller.chords.isEmpty
              ? null
              : actions.chooseKey,
        ),
        QuietButton(
          icon: const Icon(Icons.speed),
          label: formatSpeed(l10n, snapshot.speed),
          tooltip: l10n.practiceSpeed,
          highlighted: snapshot.speed != 1,
          onPressed: canChangeSpeed ? actions.chooseSpeed : null,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _KeyIcon extends StatelessWidget {
  const _KeyIcon();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 28,
    height: 24,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(left: -3, top: 1, child: Icon(Icons.music_note_rounded)),
        Positioned(
          left: 10,
          top: 1,
          child: Icon(Icons.height_rounded, size: 22),
        ),
      ],
    ),
  );
}
