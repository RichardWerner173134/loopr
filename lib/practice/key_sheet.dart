import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/chord_naming.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'bar_colors.dart';
import 'practice_controller.dart';
import 'version_switch.dart';

Future<void> showKeySheet(
  BuildContext context, {
  required PracticeController controller,
  required ValueNotifier<double> coveredHeight,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  barrierColor: Colors.transparent,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (context) =>
      _KeySheet(controller: controller, coveredHeight: coveredHeight),
);

enum _Step { askWritten, shift, pickTone }

class _KeySheet extends StatefulWidget {
  const _KeySheet({required this.controller, required this.coveredHeight});

  final PracticeController controller;
  final ValueNotifier<double> coveredHeight;

  @override
  State<_KeySheet> createState() => _KeySheetState();
}

class _KeySheetState extends State<_KeySheet> {
  late _Step _step = widget.controller.isTransposed
      ? _Step.shift
      : _Step.askWritten;

  void _go(_Step step) => setState(() => _step = step);

  void _reportCoveredHeight() =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !(ModalRoute.isCurrentOf(context) ?? false)) return;
        widget.coveredHeight.value = context.size!.height;
      });

  @override
  Widget build(BuildContext context) {
    _reportCoveredHeight();
    final colors = BarColors.of(context);
    return SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          child: Material(
            color: colors.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: colors.panelBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => switch (_step) {
                  _Step.askWritten => _buildQuestion(context),
                  _Step.shift => _buildShift(context),
                  _Step.pickTone => _buildTones(context),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _KeyHeader(
          title: l10n.practiceKeyQuestion,
          hint: l10n.practiceKeyQuestionHint,
        ),
        Row(
          spacing: 8,
          children: [
            for (final version in ChordVersion.values)
              Expanded(
                child: _BigTile(
                  onTap: () {
                    widget.controller.setWrittenVersion(version);
                    _go(_Step.shift);
                  },
                  child: Text(
                    switch (version) {
                      ChordVersion.original => l10n.practiceKeyWroteOriginal,
                      ChordVersion.mine => l10n.practiceKeyWroteMine,
                    },
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildShift(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final semitones = controller.semitones;
    Widget stepButton(IconData icon, String tooltip, int target) {
      final chord = controller.firstChordShiftedBy(target);
      return Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 88,
          child: _BigTile(
            onTap: () => controller.transposeBy(target),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(icon, size: 34), Text(chord?.label ?? '')],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _KeyHeader(
          title: l10n.practiceKey,
          hint: l10n.practiceKeyHint,
          onDone: () => closePopup<void>(context),
        ),
        Row(
          children: [
            stepButton(Icons.remove, l10n.practiceKeyLower, semitones - 1),
            Expanded(child: _buildVersions(context)),
            stepButton(Icons.add, l10n.practiceKeyHigher, semitones + 1),
          ],
        ),
      ],
    );
  }

  Widget _buildVersions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final semitones = controller.semitones;
    final written = controller.writtenVersion;
    final colors = BarColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final version in ChordVersion.values) ...[
              if (version == ChordVersion.mine)
                Icon(
                  written == ChordVersion.original
                      ? Icons.arrow_forward
                      : Icons.arrow_back,
                  color: colors.mutedText,
                  size: 22,
                ),
              Expanded(
                child: _VersionChord(
                  name: versionName(l10n, version),
                  chord: controller.firstChordShiftedBy(
                    version == written ? 0 : semitones,
                  ),
                  isAdjusted: version != written,
                  tooltip: version == written
                      ? l10n.practiceKeyChangeWritten
                      : l10n.practiceKeyPickTone,
                  onTap: () => _go(
                    version == written ? _Step.askWritten : _Step.pickTone,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          semitones == 0
              ? l10n.practiceKeySame
              : l10n.practiceKeySemitones(
                  '${semitones > 0 ? '+' : '−'}${semitones.abs()}',
                  semitones.abs(),
                ),
          maxLines: 1,
          style: TextStyle(fontSize: 13, color: colors.mutedText),
        ),
      ],
    );
  }

  Widget _buildTones(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final written = controller.firstWrittenChord;
    if (written == null) return const SizedBox.shrink();
    final other = versionName(l10n, controller.writtenVersion.other);
    Widget toneTile(int pitch) {
      final semitones = nearestShift(pitch - pitchOf(written));
      return Expanded(
        child: _ToneTile(
          label: controller.firstChordShiftedBy(semitones)!.label,
          isChosen: semitones == controller.semitones,
          onTap: () {
            controller.transposeBy(semitones);
            _go(_Step.shift);
          },
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        _KeyHeader(
          title: l10n.practiceKeyToneTitle(written.label),
          hint: other,
          onDone: () => closePopup<void>(context),
        ),
        for (final firstPitch in const [0, 6])
          Row(
            spacing: 6,
            children: [for (var i = 0; i < 6; i++) toneTile(firstPitch + i)],
          ),
      ],
    );
  }
}

class _KeyHeader extends StatelessWidget {
  const _KeyHeader({required this.title, required this.hint, this.onDone});

  final String title;
  final String hint;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 4, 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(
                hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: BarColors.of(context).mutedText,
                ),
              ),
            ],
          ),
        ),
        if (onDone != null)
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: onDone,
            child: Text(AppLocalizations.of(context).practiceKeyDone),
          ),
      ],
    ),
  );
}

class _BigTile extends StatelessWidget {
  const _BigTile({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 76,
    child: Material(
      color: BarColors.of(context).opened,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

class _VersionChord extends StatelessWidget {
  const _VersionChord({
    required this.name,
    required this.chord,
    required this.isAdjusted,
    required this.tooltip,
    required this.onTap,
  });

  final String name;
  final ChordSymbol? chord;
  final bool isAdjusted;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isAdjusted
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isAdjusted ? colors.accent : colors.text,
                    ),
                  ),
                  Text(
                    chord?.label ?? '–',
                    style: TextStyle(
                      fontSize: 34,
                      height: 1.15,
                      fontWeight: isAdjusted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isAdjusted ? colors.accent : colors.text,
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

class _ToneTile extends StatelessWidget {
  const _ToneTile({
    required this.label,
    required this.isChosen,
    required this.onTap,
  });

  final String label;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return SizedBox(
      height: 48,
      child: Material(
        color: isChosen ? colors.accent : colors.opened,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          selected: isChosen,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isChosen ? colors.textOnActive : colors.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
