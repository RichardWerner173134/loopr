import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum ItemAction { edit, move, copy, delete }

Future<ItemAction?> showItemMenu(
  BuildContext button, {
  required String editLabel,
}) {
  final l10n = AppLocalizations.of(button);
  final box = button.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(button).overlay!.context.findRenderObject()! as RenderBox;
  final area = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return showMenu(
    context: button,
    position: RelativeRect.fromRect(area, Offset.zero & overlay.size),
    items: [
      for (final (action, label) in [
        (ItemAction.edit, editLabel),
        (ItemAction.move, l10n.libraryMove),
        (ItemAction.copy, l10n.libraryCopy),
        (ItemAction.delete, l10n.commonDelete),
      ])
        PopupMenuItem(value: action, height: 56, child: Text(label)),
    ],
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
