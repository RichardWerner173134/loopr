import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'library_menu.dart';

class SelectionHeader extends StatelessWidget {
  const SelectionHeader({
    super.key,
    required this.count,
    required this.onClose,
  });

  final int count;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 68,
      child: Row(
        children: [
          const SizedBox(width: 4),
          IconButton(
            tooltip: l10n.librarySelectEnd,
            onPressed: onClose,
            icon: const Icon(Icons.close),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              l10n.librarySelectedCount(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.count,
    required this.editLabel,
    required this.onAction,
  });

  final int count;
  final String editLabel;
  final ValueChanged<ItemAction> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            spacing: 8,
            children: [
              for (final (action, icon, label) in [
                (
                  ItemAction.move,
                  Icons.drive_file_move_outlined,
                  l10n.libraryMove,
                ),
                (ItemAction.copy, Icons.copy, l10n.libraryCopy),
                if (count == 1)
                  (ItemAction.edit, Icons.edit_outlined, editLabel),
                (ItemAction.delete, Icons.delete_outline, l10n.commonDelete),
              ])
                Expanded(
                  child: _SelectionButton(
                    icon: icon,
                    label: label,
                    onTap: count == 0 ? null : () => onAction(action),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionButton extends StatelessWidget {
  const _SelectionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final color = onTap == null ? colors.disabledText : colors.text;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: colors.tile,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                const SizedBox(height: 4),
                Icon(icon, color: color),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: color),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
