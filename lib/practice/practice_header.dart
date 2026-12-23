import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'practice_actions.dart';
import 'practice_buttons.dart';
import 'practice_notice.dart';

class PracticeHeader extends StatelessWidget {
  const PracticeHeader({
    super.key,
    required this.actions,
    required this.layoutName,
    required this.layoutIcon,
    required this.onSwitchLayout,
    required this.onBack,
  });

  static double heightFor(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(44).clamp(52, 76);

  final PracticeActions actions;
  final String layoutName;
  final IconData layoutIcon;
  final VoidCallback onSwitchLayout;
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
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: actions.notices,
            builder: (context, notice, _) => notice == null
                ? _buildTitle(context)
                : _NoticeRow(notice: notice, notices: actions.notices),
          ),
        ),
      ],
    ),
  );

  Widget _buildTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snapshot = actions.controller.snapshot;
    final canChangeSpeed =
        !actions.controller.isLoading && snapshot.availableSpeeds.length > 1;
    return Row(
      children: [
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Text(
              actions.controller.song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        QuietButton(
          icon: Icons.speed,
          label: l10n.practiceSpeedValue(snapshot.speed),
          tooltip: l10n.practiceSpeed,
          highlighted: snapshot.speed != 1,
          onPressed: canChangeSpeed ? actions.chooseSpeed : null,
        ),
        QuietButton(
          icon: layoutIcon,
          label: layoutName,
          tooltip: l10n.practiceLayoutSwitch(layoutName),
          onPressed: onSwitchLayout,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice, required this.notices});

  final PracticeNotice notice;
  final PracticeNoticeController notices;

  void _runAction() {
    notices.hide();
    notice.onAction?.call();
  }

  @override
  Widget build(BuildContext context) {
    final actionLabel = notice.actionLabel;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.6,
              child: Text(
                notice.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        if (actionLabel != null)
          Flexible(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _runAction,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(actionLabel)),
            ),
          ),
        const SizedBox(width: 4),
      ],
    );
  }
}
