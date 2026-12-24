import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'bar_colors.dart';
import 'practice_controller.dart';

String versionName(AppLocalizations l10n, ChordVersion version) =>
    switch (version) {
      ChordVersion.original => l10n.practiceVersionOriginal,
      ChordVersion.mine => l10n.practiceVersionMine,
    };

class VersionSwitch extends StatelessWidget {
  const VersionSwitch({super.key, required this.controller});

  static const width = 184.0;
  static const height = 48.0;

  final PracticeController controller;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Material(
      color: BarColors.of(context).pill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final version in ChordVersion.values)
            Expanded(
              child: _VersionHalf(
                name: versionName(AppLocalizations.of(context), version),
                chords: controller.firstChordsIn(version),
                isShown: version == controller.shownVersion,
                onTap: () => controller.showVersion(version),
              ),
            ),
        ],
      ),
    ),
  );
}

class _VersionHalf extends StatelessWidget {
  const _VersionHalf({
    required this.name,
    required this.chords,
    required this.isShown,
    required this.onTap,
  });

  final String name;
  final List<ChordSymbol> chords;
  final bool isShown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isShown,
      button: true,
      child: Material(
        color: isShown ? colors.opened : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isShown ? FontWeight.w700 : FontWeight.w400,
                      color: isShown ? colors.accent : colors.mutedText,
                    ),
                  ),
                  Text(
                    [for (final chord in chords) chord.label].join('  '),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isShown ? FontWeight.w600 : FontWeight.w400,
                      color: isShown ? colors.text : colors.mutedText,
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
