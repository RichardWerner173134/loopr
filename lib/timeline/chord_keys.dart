import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

class ChordKeys extends StatelessWidget {
  const ChordKeys({super.key, required this.chord, required this.onChanged});

  static const _naturals = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
  static const _withoutSharp = {'E', 'B'};
  static const _withoutFlat = {'C', 'F'};
  static const _upperQualities = [
    ChordQuality.major,
    ChordQuality.minor,
    ChordQuality.minor7,
    ChordQuality.dominant7,
    ChordQuality.major7,
  ];
  static const _lowerQualities = [
    ChordQuality.sus2,
    ChordQuality.sus4,
    ChordQuality.diminished,
    ChordQuality.augmented,
    ChordQuality.power,
  ];

  final ChordSymbol chord;
  final ValueChanged<ChordSymbol> onChanged;

  String get _natural => chord.root[0];
  String get _accidental => chord.root.substring(1);

  void _changeRoot(String root) => onChanged(ChordSymbol(root, chord.quality));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Row(
          spacing: 5,
          children: [
            for (final natural in _naturals)
              Expanded(
                child: _Key(
                  text: natural,
                  isSelected: natural == _natural,
                  onTap: () => _changeRoot(natural),
                ),
              ),
          ],
        ),
        _buildRow(
          l10n,
          accidental: '#',
          accidentalLabel: l10n.timelineSharpsLabel,
          isPossible: !_withoutSharp.contains(_natural),
          qualities: _upperQualities,
        ),
        _buildRow(
          l10n,
          accidental: 'b',
          accidentalLabel: l10n.timelineFlatsLabel,
          isPossible: !_withoutFlat.contains(_natural),
          qualities: _lowerQualities,
        ),
      ],
    );
  }

  Widget _buildRow(
    AppLocalizations l10n, {
    required String accidental,
    required String accidentalLabel,
    required bool isPossible,
    required List<ChordQuality> qualities,
  }) => Row(
    spacing: 5,
    children: [
      Expanded(
        child: _Key(
          text: accidental,
          semanticsLabel: accidentalLabel,
          isOutlined: true,
          isSelected: _accidental == accidental,
          onTap: !isPossible
              ? null
              : () => _changeRoot(
                  _accidental == accidental ? _natural : '$_natural$accidental',
                ),
        ),
      ),
      for (final quality in qualities)
        Expanded(
          child: _Key(
            text: switch (quality) {
              ChordQuality.major ||
              ChordQuality.minor => l10n.timelineChordQuality(quality.name),
              _ => quality.suffix,
            },
            semanticsLabel: l10n.timelineChordQuality(quality.name),
            isSelected: quality == chord.quality,
            onTap: () => onChanged(ChordSymbol(chord.root, quality)),
          ),
        ),
    ],
  );
}

class _Key extends StatelessWidget {
  const _Key({
    required this.text,
    required this.isSelected,
    required this.onTap,
    this.semanticsLabel,
    this.isOutlined = false,
  });

  final String text;
  final String? semanticsLabel;
  final bool isSelected;
  final bool isOutlined;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = isSelected ? colors.onPrimaryFixed : colors.onSurface;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: semanticsLabel ?? text,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSelected
            ? colors.primaryFixed
            : isOutlined
            ? Colors.transparent
            : colors.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isOutlined && !isSelected
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: onTap == null ? color.withValues(alpha: 0.38) : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
