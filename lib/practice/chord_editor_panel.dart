import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../timeline/chord_keys.dart';
import '../timeline/timeline_formats.dart';
import 'bar_colors.dart';
import 'chord_editing.dart';
import 'practice_actions.dart';

class ChordEditorPanel extends StatelessWidget {
  const ChordEditorPanel({super.key, required this.actions});

  final PracticeActions actions;

  ChordEditing get _editing => actions.editing;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_editing, _editing.controller]),
    builder: (context, _) {
      final chord = _editing.chord;
      if (chord == null) return const SizedBox.shrink();
      return Material(
        color: BarColors.of(context).pill,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: SafeArea(
          top: false,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  switch (_editing.page) {
                    ChordPage.name => ChordKeys(
                      chord: chord.chord,
                      onChanged: _editing.changeName,
                    ),
                    ChordPage.time => _TimeSteps(
                      position: chord.position,
                      onMove: _editing.moveBy,
                    ),
                  },
                  _buildNavigation(context, chord),
                  _buildActions(context, chord),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _buildNavigation(BuildContext context, ChordEvent chord) {
    final l10n = AppLocalizations.of(context);
    Widget neighbourButton(int offset, IconData icon, String tooltip) =>
        IconButton(
          tooltip: tooltip,
          constraints: const BoxConstraints.tightFor(width: 44, height: 52),
          onPressed: _editing.neighbour(offset) == null
              ? null
              : () => _editing.selectNeighbour(offset),
          icon: Icon(icon),
        );
    return Row(
      children: [
        neighbourButton(-1, Icons.chevron_left, l10n.practiceChordPrevious),
        neighbourButton(1, Icons.chevron_right, l10n.practiceChordNext),
        const SizedBox(width: 4),
        for (final (page, label, value) in [
          (ChordPage.name, l10n.practiceChordName, chord.chord.label),
          (
            ChordPage.time,
            l10n.practiceChordTime,
            formatPreciseTime(l10n, chord.position, 1),
          ),
        ])
          Expanded(
            child: _PageTab(
              label: label,
              value: value,
              isSelected: _editing.page == page,
              onTap: () => _editing.showPage(page),
            ),
          ),
        const SizedBox(width: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 52),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: _editing.close,
          child: Text(l10n.practiceChordDone),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, ChordEvent chord) {
    final l10n = AppLocalizations.of(context);
    final isPlaying = _editing.isPassagePlaying;
    return Row(
      spacing: 8,
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 52),
            foregroundColor: BarColors.of(context).text,
          ),
          onPressed: () => actions.deleteChord(chord),
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.commonDelete),
        ),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 52),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: _editing.togglePassage,
            icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(switch ((_editing.page, isPlaying)) {
                (_, true) => l10n.practiceChordPassageStop,
                (ChordPage.name, _) => l10n.practiceChordPassage,
                (ChordPage.time, _) => l10n.practiceChordOnset,
              }),
            ),
          ),
        ),
      ],
    );
  }
}

class _PageTab extends StatelessWidget {
  const _PageTab({
    required this.label,
    required this.value,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? colors.opened : colors.tile,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: text.labelMedium),
                  Text(
                    value,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSelected ? colors.accentText : colors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeSteps extends StatelessWidget {
  const _TimeSteps({required this.position, required this.onMove});

  static const _large = Duration(milliseconds: 500);
  static const _small = Duration(milliseconds: 100);

  final Duration position;
  final ValueChanged<Duration> onMove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget step(Duration step, String label, String direction) => Expanded(
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 2),
          backgroundColor: BarColors.of(context).tile,
          foregroundColor: BarColors.of(context).text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => onMove(step),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: Theme.of(context).textTheme.titleMedium),
              Text(direction, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
    final earlier = l10n.practiceChordEarlier;
    final later = l10n.practiceChordLater;
    return Row(
      spacing: 6,
      children: [
        step(-_large, l10n.practiceChordStepLargeBack, earlier),
        step(-_small, l10n.practiceChordStepBack, earlier),
        step(_small, l10n.practiceChordStep, later),
        step(_large, l10n.practiceChordStepLarge, later),
      ],
    );
  }
}
