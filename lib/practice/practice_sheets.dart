import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum EntryAction { edit, delete }

Future<T?> showPracticeSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );

Future<EntryAction?> showEntryActions(
  BuildContext context, {
  required String title,
  required String editLabel,
}) => showPracticeSheet(
  context,
  _EntryActions(title: title, editLabel: editLabel),
);

Future<String?> showNameSheet(
  BuildContext context, {
  required String title,
  required String? initialName,
}) => showPracticeSheet(
  context,
  _NameForm(title: title, initialName: initialName),
);

Future<double?> showSpeedSheet(
  BuildContext context, {
  required List<double> speeds,
  required double current,
}) =>
    showPracticeSheet(context, _SpeedChoice(speeds: speeds, current: current));

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _EntryActions extends StatelessWidget {
  const _EntryActions({required this.title, required this.editLabel});

  final String title;
  final String editLabel;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SheetTitle(title),
      ListTile(
        leading: const Icon(Icons.edit_outlined),
        title: Text(editLabel),
        onTap: () => Navigator.pop(context, EntryAction.edit),
      ),
      ListTile(
        leading: const Icon(Icons.delete_outline),
        title: Text(AppLocalizations.of(context).commonDelete),
        onTap: () => Navigator.pop(context, EntryAction.delete),
      ),
    ],
  );
}

class _NameForm extends StatefulWidget {
  const _NameForm({required this.title, required this.initialName});

  final String title;
  final String? initialName;

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _name.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(widget.title),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: l10n.practiceName),
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              tooltip: l10n.commonSave,
              onPressed: _submit,
              icon: const Icon(Icons.check),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpeedChoice extends StatelessWidget {
  const _SpeedChoice({required this.speeds, required this.current});

  final List<double> speeds;
  final double current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(l10n.practiceSpeed),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final speed in speeds)
              _SpeedButton(speed: speed, selected: speed == current),
          ],
        ),
      ],
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed, required this.selected});

  final double speed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(80, 56),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
    final label = Text(AppLocalizations.of(context).practiceSpeedValue(speed));
    void choose() => Navigator.pop(context, speed);
    return Semantics(
      selected: selected,
      child: selected
          ? FilledButton(style: style, onPressed: choose, child: label)
          : FilledButton.tonal(style: style, onPressed: choose, child: label),
    );
  }
}

class SelectableEntry extends StatelessWidget {
  const SelectableEntry({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.detail,
    this.buttons = const [],
  });

  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback onSelected;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Row(
      children: [
        Expanded(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            horizontalTitleGap: 12,
            minLeadingWidth: 24,
            selected: selected,
            leading: Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: detail == null ? null : Text(detail),
            onTap: onSelected,
          ),
        ),
        ...buttons,
      ],
    );
  }
}

class SheetIconButton extends StatelessWidget {
  const SheetIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const constraints = BoxConstraints(minWidth: 48, minHeight: 48);
    return filled
        ? IconButton.filledTonal(
            constraints: constraints,
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon),
          )
        : IconButton(
            constraints: constraints,
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon),
          );
  }
}
