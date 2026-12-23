import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../l10n/app_localizations.dart';

Future<String?> showRenameSongDialog(
  BuildContext context, {
  required String currentTitle,
}) => showDialog<String>(
  context: context,
  builder: (_) => _RenameSongDialog(currentTitle: currentTitle),
);

Future<bool?> confirmDeleteSong(
  BuildContext context, {
  required String title,
}) => showDialog<bool>(
  context: context,
  builder: (_) => _DeleteSongDialog(title: title),
);

class _RenameSongDialog extends StatefulWidget {
  const _RenameSongDialog({required this.currentTitle});

  final String currentTitle;

  @override
  State<_RenameSongDialog> createState() => _RenameSongDialogState();
}

class _RenameSongDialogState extends State<_RenameSongDialog> {
  late final _title = TextEditingController(text: widget.currentTitle)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.currentTitle.length,
    );

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isNotEmpty) closePopup(context, title);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.libraryRenameTitle),
      content: TypedInputGuard(
        controllers: [_title],
        child: TextField(
          controller: _title,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onEditingComplete: _submit,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: l10n.libraryTitleLabel,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => closePopup(context),
          child: Text(l10n.commonCancel),
        ),
        ValueListenableBuilder(
          valueListenable: _title,
          builder: (_, value, _) => FilledButton(
            onPressed: value.text.trim().isEmpty ? null : _submit,
            child: Text(l10n.commonSave),
          ),
        ),
      ],
    );
  }
}

class _DeleteSongDialog extends StatelessWidget {
  const _DeleteSongDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.libraryDeleteTitle),
      content: Text(l10n.libraryDeleteBody(title)),
      actions: [
        TextButton(
          onPressed: () => closePopup(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => closePopup(context, true),
          child: Text(l10n.commonDelete),
        ),
      ],
    );
  }
}
