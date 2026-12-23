import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'practice_controller.dart';
import 'practice_format.dart';

enum EntryAction { edit, delete }

enum LoopAction { rename, delete }

Future<T?> _showPracticeSheet<T>(BuildContext context, Widget child) =>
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
}) => _showPracticeSheet(
  context,
  _EntryActions(title: title, editLabel: editLabel),
);

Future<String?> showNameSheet(
  BuildContext context, {
  required String title,
  required String? initialName,
}) => _showPracticeSheet(
  context,
  _NameForm(title: title, initialName: initialName),
);

Future<double?> showSpeedSheet(
  BuildContext context, {
  required List<double> speeds,
  required double current,
}) =>
    _showPracticeSheet(context, _SpeedChoice(speeds: speeds, current: current));

Future<LoopAction?> showLoopSheet(
  BuildContext context, {
  required PracticeController controller,
  required int loopId,
}) => _showPracticeSheet(
  context,
  _LoopEditor(controller: controller, loopId: loopId),
);

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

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
      _SheetTitle(title),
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
        _SheetTitle(widget.title),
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
        _SheetTitle(l10n.practiceSpeed),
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

class _LoopEditor extends StatelessWidget {
  const _LoopEditor({required this.controller, required this.loopId});

  final PracticeController controller;
  final int loopId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final loop = controller.loopById(loopId);
      if (loop == null) return const SizedBox.shrink();
      final step = PracticeController.nudgeStep.inMilliseconds;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(loopLabel(l10n, loop)),
          _NudgeRow(
            label: l10n.practiceLoopStart(formatPreciseTime(l10n, loop.start)),
            earlierTooltip: l10n.practiceLoopStartEarlier(step),
            laterTooltip: l10n.practiceLoopStartLater(step),
            onNudge: (later) =>
                controller.nudgeLoop(loopId, LoopEdge.start, later: later),
          ),
          const SizedBox(height: 8),
          _NudgeRow(
            label: l10n.practiceLoopEnd(formatPreciseTime(l10n, loop.end)),
            earlierTooltip: l10n.practiceLoopEndEarlier(step),
            laterTooltip: l10n.practiceLoopEndLater(step),
            onNudge: (later) =>
                controller.nudgeLoop(loopId, LoopEdge.end, later: later),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.pop(context, LoopAction.rename),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.commonRename),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.pop(context, LoopAction.delete),
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.commonDelete),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _NudgeRow extends StatelessWidget {
  const _NudgeRow({
    required this.label,
    required this.earlierTooltip,
    required this.laterTooltip,
    required this.onNudge,
  });

  final String label;
  final String earlierTooltip;
  final String laterTooltip;
  final ValueChanged<bool> onNudge;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _buildButton(Icons.remove, earlierTooltip, later: false),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: Theme.of(context).textTheme.titleLarge),
        ),
      ),
      _buildButton(Icons.add, laterTooltip, later: true),
    ],
  );

  Widget _buildButton(IconData icon, String tooltip, {required bool later}) =>
      IconButton.filledTonal(
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        tooltip: tooltip,
        onPressed: () => onNudge(later),
        icon: Icon(icon),
      );
}
