import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum ItemAction { edit, move, copy, delete }

Future<ItemAction?> showItemMenu(
  BuildContext button, {
  required String editLabel,
}) {
  final l10n = AppLocalizations.of(button);
  return _showMenuAt(button, [
    (ItemAction.edit, editLabel),
    (ItemAction.move, l10n.libraryMove),
    (ItemAction.copy, l10n.libraryCopy),
    (ItemAction.delete, l10n.commonDelete),
  ]);
}

Future<LibraryAction?> showLibraryMenu(
  BuildContext button, {
  required bool canExport,
}) {
  final l10n = AppLocalizations.of(button);
  return _showMenuAt(button, [
    (LibraryAction.importSongs, l10n.libraryImport),
    if (canExport) (LibraryAction.exportSongs, l10n.libraryExport),
  ]);
}

Future<T?> _showMenuAt<T>(BuildContext button, List<(T, String)> entries) {
  final box = button.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(button).overlay!.context.findRenderObject()! as RenderBox;
  final area = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return showMenu(
    context: button,
    position: RelativeRect.fromRect(area, Offset.zero & overlay.size),
    items: [
      for (final (action, label) in entries)
        PopupMenuItem(value: action, height: 56, child: Text(label)),
    ],
  );
}

enum LibraryAction { importSongs, exportSongs }

class LibraryMenuButton extends StatelessWidget {
  const LibraryMenuButton({super.key, required this.onMenu});

  final ValueChanged<BuildContext> onMenu;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) => IconButton(
      tooltip: AppLocalizations.of(context).libraryMenu,
      onPressed: () => onMenu(context),
      icon: const Icon(Icons.more_vert),
    ),
  );
}

class ItemMenuButton extends StatelessWidget {
  const ItemMenuButton({super.key, required this.name, required this.onMenu});

  final String name;
  final ValueChanged<BuildContext> onMenu;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Builder(
      builder: (context) => IconButton(
        tooltip: AppLocalizations.of(context).librarySongMenu(name),
        onPressed: () => onMenu(context),
        icon: const Icon(Icons.more_vert),
      ),
    ),
  );
}
