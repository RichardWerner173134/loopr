import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'library_menu.dart';
import 'library_tree.dart';

class FolderGrid extends StatelessWidget {
  const FolderGrid({
    super.key,
    required this.tree,
    required this.folders,
    required this.selectedIds,
    required this.onTap,
    required this.onLongPress,
    this.onMenu,
  });

  final LibraryTree tree;
  final List<Folder> folders;
  final Set<int> selectedIds;
  final ValueChanged<Folder> onTap;
  final ValueChanged<Folder> onLongPress;
  final void Function(Folder folder, BuildContext button)? onMenu;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Column(
      spacing: 8,
      children: [
        for (var i = 0; i < folders.length; i += 2)
          Row(
            spacing: 8,
            children: [
              Expanded(child: _tile(folders[i])),
              Expanded(
                child: i + 1 < folders.length
                    ? _tile(folders[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
      ],
    ),
  );

  Widget _tile(Folder folder) => _FolderTile(
    name: folder.name,
    songCount: tree.songCount(folder.id),
    isSelected: selectedIds.contains(folder.id),
    onTap: () => onTap(folder),
    onLongPress: () => onLongPress(folder),
    onMenu: switch (onMenu) {
      final onMenu? => (button) => onMenu(folder, button),
      null => null,
    },
  );
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.name,
    required this.songCount,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    required this.onMenu,
  });

  final String name;
  final int songCount;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<BuildContext>? onMenu;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.opened : colors.tile,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
              child: Row(
                children: [
                  Icon(
                    isSelected ? Icons.check_circle : Icons.folder,
                    size: 26,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium,
                        ),
                        Text(
                          AppLocalizations.of(context)
                              .librarySongCount(songCount),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onMenu case final onMenu?)
                    ItemMenuButton(name: name, onMenu: onMenu),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
