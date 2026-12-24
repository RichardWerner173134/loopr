import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'library_tree.dart';

class FolderPicker extends StatelessWidget {
  const FolderPicker({
    super.key,
    required this.tree,
    required this.onPick,
    this.whyBlocked = _neverBlocked,
  });

  final LibraryTree tree;
  final ValueChanged<int?> onPick;
  final String? Function(int? folderId) whyBlocked;

  static String? _neverBlocked(int? _) => null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _FolderRow(
          icon: Icons.home,
          name: l10n.libraryTitle,
          hint: whyBlocked(null) ?? l10n.libraryNoFolder,
          onTap: whyBlocked(null) == null ? () => onPick(null) : null,
        ),
        for (final (folder, depth) in _flattened(null, 0))
          _FolderRow(
            icon: Icons.folder,
            name: folder.name,
            depth: depth,
            hint: whyBlocked(folder.id),
            onTap: whyBlocked(folder.id) == null
                ? () => onPick(folder.id)
                : null,
          ),
      ],
    );
  }

  Iterable<(Folder, int)> _flattened(int? parentId, int depth) sync* {
    for (final folder in tree.foldersIn(parentId)) {
      yield (folder, depth);
      yield* _flattened(folder.id, depth + 1);
    }
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({
    required this.icon,
    required this.name,
    required this.onTap,
    this.hint,
    this.depth = 0,
  });

  static const _indent = 28.0;
  static const _deepestIndent = 5;

  final IconData icon;
  final String name;
  final String? hint;
  final int depth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    final isEnabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: EdgeInsets.only(
            left: 8 + min(depth, _deepestIndent) * _indent,
            right: 10,
          ),
          child: Row(
            children: [
              Icon(icon, color: isEnabled ? colors.accent : colors.mutedText),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontSize: 18,
                    color: isEnabled ? colors.text : colors.mutedText,
                  ),
                ),
              ),
              if (hint case final hint?)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.35,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: colors.mutedText),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
