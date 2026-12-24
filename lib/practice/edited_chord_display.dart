import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../timeline/timeline_formats.dart';
import 'bar_colors.dart';
import 'chord_editing.dart';

class EditedChordDisplay extends StatelessWidget {
  const EditedChordDisplay({super.key, required this.editing});

  final ChordEditing editing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = BarColors.of(context);
    final chord = editing.chord;
    if (chord == null) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.practiceChordEditing,
                  style: text.labelMedium?.copyWith(color: colors.mutedText),
                ),
                Text(
                  chord.chord.label,
                  style: text.headlineMedium?.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (editing.before case final before?)
          Flexible(
            child: TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                backgroundColor: colors.tile,
                foregroundColor: colors.text,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: editing.revert,
              icon: const Icon(Icons.undo, size: 20),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.practiceChordBefore(
                    before.chord.label,
                    formatPreciseTime(l10n, before.position, 1),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
