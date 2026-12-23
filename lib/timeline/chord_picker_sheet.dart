import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

const _sharpRoots = [
  ...['C', 'C#', 'D', 'D#', 'E', 'F'],
  ...['F#', 'G', 'G#', 'A', 'A#', 'B'],
];
const _flatRoots = [
  ...['C', 'Db', 'D', 'Eb', 'E', 'F'],
  ...['Gb', 'G', 'Ab', 'A', 'Bb', 'B'],
];

class ChordPickerSheet extends StatefulWidget {
  const ChordPickerSheet({super.key, this.initial});

  final ChordSymbol? initial;

  @override
  State<ChordPickerSheet> createState() => _ChordPickerSheetState();
}

class _ChordPickerSheetState extends State<ChordPickerSheet> {
  late bool _useFlats;
  late int _rootIndex;
  late ChordQuality _quality;

  List<String> get _roots => _useFlats ? _flatRoots : _sharpRoots;
  ChordSymbol get _chord => ChordSymbol(_roots[_rootIndex], _quality);

  @override
  void initState() {
    super.initState();
    final root = widget.initial?.root ?? 'C';
    _useFlats = _flatRoots.contains(root) && !_sharpRoots.contains(root);
    _rootIndex = math.max(0, _roots.indexOf(root));
    _quality = widget.initial?.quality ?? ChordQuality.major;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          Flexible(child: SingleChildScrollView(child: _buildChoices(context))),
          const SizedBox(height: 16),
          _buildActions(context),
        ],
      ),
    ),
  );

  Widget _buildHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(child: _ChordPreview(_chord)),
        SizedBox(
          width: 56,
          child: _Choice(
            text: l10n.timelineSharps,
            semanticsLabel: l10n.timelineSharpsLabel,
            isSelected: !_useFlats,
            onTap: () => setState(() => _useFlats = false),
          ),
        ),
        SizedBox(
          width: 56,
          child: _Choice(
            text: l10n.timelineFlats,
            semanticsLabel: l10n.timelineFlatsLabel,
            isSelected: _useFlats,
            onTap: () => setState(() => _useFlats = true),
          ),
        ),
      ],
    );
  }

  Widget _buildChoices(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.timelineChordRoot),
        _ChoiceGrid(
          columns: 4,
          children: [
            for (final (index, root) in _roots.indexed)
              _Choice(
                text: root,
                semanticsLabel: root,
                isSelected: index == _rootIndex,
                onTap: () => setState(() => _rootIndex = index),
              ),
          ],
        ),
        _Heading(l10n.timelineChordType),
        _ChoiceGrid(
          columns: 5,
          children: [
            for (final quality in ChordQuality.values)
              _Choice(
                text: _qualityText(l10n, quality),
                semanticsLabel: l10n.timelineChordQuality(quality.name),
                isSelected: quality == _quality,
                onTap: () => setState(() => _quality = quality),
              ),
          ],
        ),
      ],
    );
  }

  String _qualityText(AppLocalizations l10n, ChordQuality quality) =>
      switch (quality) {
        ChordQuality.major ||
        ChordQuality.minor => l10n.timelineChordQuality(quality.name),
        _ => quality.suffix,
      };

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

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      for (var i = 0; i < children.length; i += columns)
        Row(
          spacing: 8,
          children: [
            for (final child in children.skip(i).take(columns))
              Expanded(child: child),
          ],
        ),
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.text,
    required this.semanticsLabel,
    required this.isSelected,
    required this.onTap,
  });

  final String text;
  final String semanticsLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.primary : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isSelected ? colors.onPrimary : colors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
