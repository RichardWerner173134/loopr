import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'chord_keys.dart';

class ChordPickerSheet extends StatefulWidget {
  const ChordPickerSheet({super.key, this.initial});

  final ChordSymbol? initial;

  @override
  State<ChordPickerSheet> createState() => _ChordPickerSheetState();
}

class _ChordPickerSheetState extends State<ChordPickerSheet> {
  late ChordSymbol _chord =
      widget.initial ?? const ChordSymbol('C', ChordQuality.major);

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                spacing: 12,
                children: [
                  _ChordPreview(_chord),
                  ChordKeys(
                    chord: _chord,
                    onChanged: (chord) => setState(() => _chord = chord),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildActions(context),
        ],
      ),
    ),
  );

  Widget _buildActions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const minimumSize = Size(64, 56);
    return Row(
      spacing: 8,
      children: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: minimumSize),
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: minimumSize),
            onPressed: () => Navigator.pop(context, _chord),
            child: Text(l10n.timelineChordApply),
          ),
        ),
      ],
    );
  }
}

class _ChordPreview extends StatelessWidget {
  const _ChordPreview(this.chord);

  final ChordSymbol chord;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        chord.label,
        key: const ValueKey('chordPreview'),
        style: Theme.of(context).textTheme.displayMedium
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}
