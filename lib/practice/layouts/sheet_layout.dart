import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../practice_parts.dart';
import '../split_pill.dart';
import 'practice_layout.dart';

const sheetLayout = PracticeLayout(
  nameOf: _name,
  icon: Icons.notes,
  portrait: _portrait,
  landscape: _landscape,
);

const _playSize = 72.0;
const _toolbarHeight = 60.0;
const _minSheetHeight = 160.0;
const _gap = 8.0;

String _name(AppLocalizations l10n) => l10n.practiceLayoutSheet;

Widget _portrait(PracticeParts parts, Size screen) => Column(
  children: [
    parts.header,
    if (parts.video == null) ...[
      ChordStrip(parts: parts, height: 56),
      parts.pills,
    ] else
      _VideoBand(parts: parts, screen: screen),
    Expanded(child: parts.hostSheets(_SheetWithToolbar(parts: parts))),
  ],
);

Widget _landscape(PracticeParts parts, Size screen) => Row(
  children: [
    SizedBox(
      width: parts.sideColumnWidth(screen),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            if (parts.video case final video?)
              SizedBox(height: parts.videoMinSide, child: video)
            else
              Expanded(child: FittedChords(parts: parts)),
            Expanded(child: _StackedPills(parts: parts)),
          ],
        ),
      ),
    ),
    Expanded(
      child: Column(
        children: [
          parts.header,
          Expanded(child: parts.hostSheets(_SheetWithToolbar(parts: parts))),
        ],
      ),
    ),
  ],
);

class _VideoBand extends StatelessWidget {
  const _VideoBand({required this.parts, required this.screen});

  static const _chordHeight = 40.0;

  final PracticeParts parts;
  final Size screen;

  @override
  Widget build(BuildContext context) {
    final pillsHeight = _StackedPills.heightFor(context);
    final height = max(
      parts.videoMinSide,
      min(pillsHeight + _chordHeight, screen.height * 0.4),
    );
    return SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(
            width: max(parts.videoMinSide, screen.width * 0.54),
            child: parts.video,
          ),
          Expanded(
            child: Column(
              children: [
                Expanded(child: FittedChords(parts: parts)),
                SizedBox(
                  height: min(pillsHeight, height),
                  child: _StackedPills(parts: parts),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StackedPills extends StatelessWidget {
  const _StackedPills({required this.parts});

  static double heightFor(BuildContext context) =>
      2 * SplitPill.heightFor(context) + 3 * _gap;

  final PracticeParts parts;

  @override
  Widget build(BuildContext context) => FillOrScroll(
    minHeight: heightFor(context),
    child: Padding(
      padding: const EdgeInsets.all(_gap),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [parts.markerPill, parts.loopPill],
      ),
    ),
  );
}

class _SheetWithToolbar extends StatelessWidget {
  const _SheetWithToolbar({required this.parts});

  final PracticeParts parts;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        bottom: _toolbarHeight,
        child: FillOrScroll(
          minHeight: _minSheetHeight,
          child: parts.sheetTimeline,
        ),
      ),
      Positioned(
        left: 0,
        right: _playSize + 2 * _gap,
        bottom: 0,
        height: _toolbarHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            parts.addMarker,
            parts.addChord,
            parts.skipBack,
            parts.skipForward,
          ],
        ),
      ),
      Positioned(right: _gap, bottom: _gap, child: parts.play(_playSize)),
    ],
  );
}
