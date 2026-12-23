import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'practice_controller.dart';
import 'practice_format.dart';
import 'practice_notice.dart';

class PracticeStatusStrip extends StatelessWidget {
  const PracticeStatusStrip({
    super.key,
    required this.controller,
    required this.notices,
    required this.onEditLoop,
  });

  final PracticeController controller;
  final PracticeNoticeController notices;
  final ValueChanged<LoopRegion> onEditLoop;

  static double heightFor(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(48).clamp(48, 88);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: heightFor(context),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ValueListenableBuilder(
        valueListenable: notices,
        builder: (context, notice, _) => _buildContent(context, notice),
      ),
    ),
  );

  Widget _buildContent(BuildContext context, PracticeNotice? notice) {
    final l10n = AppLocalizations.of(context);
    if (notice != null) return _buildNotice(notice);
    if (controller.isLoading) {
      return _MessageRow(
        text: l10n.practiceLoading,
        leading: const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    final loopStart = controller.pendingLoopStart;
    if (loopStart != null) {
      return _MessageRow(
        text: l10n.practiceLoopStartSet(formatTime(l10n, loopStart)),
        actionLabel: l10n.commonCancel,
        onAction: controller.cancelLoopStart,
      );
    }
    if (controller.loops.isEmpty) {
      return _MessageRow(text: l10n.practiceLoopHint);
    }
    return _LoopChips(controller: controller, onEditLoop: onEditLoop);
  }

  Widget _buildNotice(PracticeNotice notice) => _MessageRow(
    text: notice.text,
    actionLabel: notice.actionLabel,
    onAction: () {
      notices.hide();
      notice.onAction?.call();
    },
  );
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.text,
    this.leading,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final Widget? leading;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Row(
      children: [
        if (leading case final leading?) ...[
          leading,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ),
        if (label != null)
          Flexible(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onAction,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
            ),
          ),
      ],
    );
  }
}

class _LoopChips extends StatelessWidget {
  const _LoopChips({required this.controller, required this.onEditLoop});

  final PracticeController controller;
  final ValueChanged<LoopRegion> onEditLoop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = controller.activeLoop;
    return Row(
      children: [
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: controller.loops.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) =>
                _buildChip(l10n, controller.loops[index], active?.id),
          ),
        ),
        if (active != null)
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: l10n.practiceLoopEdit,
            onPressed: () => onEditLoop(active),
            icon: const Icon(Icons.tune),
          ),
      ],
    );
  }

  Widget _buildChip(AppLocalizations l10n, LoopRegion loop, int? activeId) =>
      Center(
        key: ValueKey(loop.id),
        child: GestureDetector(
          onLongPress: () => onEditLoop(loop),
          child: ChoiceChip(
            avatar: const Icon(Icons.repeat),
            showCheckmark: false,
            label: Text(loopLabel(l10n, loop)),
            selected: loop.id == activeId,
            onSelected: controller.isLoading
                ? null
                : (_) => controller.toggleLoop(loop.id!),
          ),
        ),
      );
}
