import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'chord_lookup.dart';
import 'chord_picker_sheet.dart';
import 'value_selector.dart';

Future<ChordSymbol?> showChordPicker(
  BuildContext context, {
  ChordSymbol? initial,
}) => showModalBottomSheet<ChordSymbol>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => ChordPickerSheet(initial: initial),
);

class ChordDisplay extends StatelessWidget {
  const ChordDisplay({super.key, required this.chords, required this.position});

  final List<ChordEvent> chords;
  final ValueListenable<Duration> position;

  @override
  Widget build(BuildContext context) {
    final lookup = ChordLookup(chords);
    if (lookup.isEmpty) return const _NoChords();
    return ValueSelector<Duration, CurrentChords>(
      listenable: position,
      selector: lookup.at,
      builder: (context, chords) => _CurrentAndNextChord(chords),
    );
  }
}

class _NoChords extends StatelessWidget {
  const _NoChords();

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: Text(
      AppLocalizations.of(context).timelineNoChords,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _CurrentAndNextChord extends StatelessWidget {
  const _CurrentAndNextChord(this.chords);

  final CurrentChords chords;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:current, :next) = chords;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [
        current == null
            ? l10n.timelineNoCurrentChordLabel
            : l10n.timelineCurrentChordLabel(current.label),
        if (next != null) l10n.timelineNextChordLabel(next.label),
      ].join(', '),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: _CurrentChord(current)),
          if (next != null) ...[
            const SizedBox(width: 24),
            Flexible(child: _NextChord(next)),
          ],
        ],
      ),
    );
  }
}

class _CurrentChord extends StatelessWidget {
  const _CurrentChord(this.chord);

  final ChordSymbol? chord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        chord?.label ?? AppLocalizations.of(context).timelineNoCurrentChord,
        style: theme.textTheme.displayLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: chord == null
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _NextChord extends StatelessWidget {
  const _NextChord(this.chord);

  final ChordSymbol chord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).timelineNextChord,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
          Text(
            chord.label,
            style: theme.textTheme.headlineMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
