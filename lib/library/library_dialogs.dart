import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../l10n/app_localizations.dart';

Future<String?> showFolderNameDialog(
  BuildContext context, {
  required String heading,
  String currentName = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _FolderNameDialog(heading: heading, currentName: currentName),
);

Future<bool?> confirmDelete(
  BuildContext context, {
  required String heading,
  required String body,
}) => showDialog<bool>(
  context: context,
  builder: (_) => _DeleteDialog(heading: heading, body: body),
);

class _FolderNameDialog extends StatefulWidget {
  const _FolderNameDialog({required this.heading, required this.currentName});

  final String heading;
  final String currentName;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final _name = TextEditingController(text: widget.currentName)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.currentName.length,
    );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) closePopup(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.heading),
      content: TypedInputGuard(
        controllers: [_name],
        child: TextField(
          controller: _name,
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
          valueListenable: _name,
          builder: (_, value, _) => FilledButton(
            onPressed: value.text.trim().isEmpty ? null : _submit,
            child: Text(l10n.commonSave),
          ),
        ),
      ],
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.heading, required this.body});

  final String heading;
  final String body;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      title: Text(heading),
      content: Text(body),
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
