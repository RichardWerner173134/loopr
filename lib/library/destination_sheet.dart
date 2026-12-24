import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'folder_picker.dart';
import 'library_tree.dart';

typedef Destination = ({bool copy, bool inNewFolder, int? folderId});

Future<Destination?> showDestinationSheet(
  BuildContext context, {
  required LibraryTree tree,
  required LibraryItems items,
  required String itemNames,
  required bool copy,
}) => showModalBottomSheet<Destination>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _DestinationSheet(
    tree: tree,
    items: items,
    itemNames: itemNames,
    copy: copy,
  ),
);

class _DestinationSheet extends StatefulWidget {
  const _DestinationSheet({
    required this.tree,
    required this.items,
    required this.itemNames,
    required this.copy,
  });

  final LibraryTree tree;
  final LibraryItems items;
  final String itemNames;
  final bool copy;

  @override
  State<_DestinationSheet> createState() => _DestinationSheetState();
}

class _DestinationSheetState extends State<_DestinationSheet> {
  late bool _copy = widget.copy;
  late final _origin = widget.tree.commonFolderOf(widget.items);
  late final _ownFolders = widget.tree.withSubfolders(widget.items.folderIds);

  String? _whyBlocked(int? folderId) {
    final l10n = AppLocalizations.of(context);
    if (_ownFolders.contains(folderId)) return l10n.libraryTargetIsChosen;
    if (!_copy && folderId == _origin) return l10n.libraryTargetIsHere;
    return null;
  }

  void _choose({int? folderId, bool inNewFolder = false}) => closePopup(
    context,
    (copy: _copy, inNewFolder: inNewFolder, folderId: folderId),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.libraryWhere, style: text.titleLarge),
                        Text(
                          widget.itemNames,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    onPressed: () => closePopup(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                expandedInsets: EdgeInsets.zero,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  selectedBackgroundColor: colors.accent,
                  selectedForegroundColor: colors.textOnActive,
                ),
                segments: [
                  ButtonSegment(
                    value: false,
                    label: _FittedLabel(l10n.libraryMove),
                  ),
                  ButtonSegment(
                    value: true,
                    label: _FittedLabel(l10n.libraryCopy),
                  ),
                ],
                selected: {_copy},
                onSelectionChanged: (selected) =>
                    setState(() => _copy = selected.single),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                child: Text(
                  _copy ? l10n.libraryCopyHint : l10n.libraryMoveHint,
                  style: text.bodyMedium?.copyWith(color: colors.mutedText),
                ),
              ),
              FolderPicker(
                tree: widget.tree,
                whyBlocked: _whyBlocked,
                onPick: (folderId) => _choose(folderId: folderId),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: () => _choose(folderId: _origin, inNewFolder: true),
                icon: const Icon(Icons.add),
                label: Text(l10n.libraryNewFolder),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FittedLabel extends StatelessWidget {
  const _FittedLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(label));
}
