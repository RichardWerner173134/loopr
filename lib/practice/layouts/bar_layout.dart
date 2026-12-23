import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../practice_parts.dart';
import 'practice_layout.dart';

const barLayout = PracticeLayout(
  nameOf: _name,
  icon: Icons.call_to_action_outlined,
  portrait: _portrait,
  landscape: _landscape,
);

const _singleRowWidth = 640.0;

String _name(AppLocalizations l10n) => l10n.practiceLayoutBar;

Widget _portrait(PracticeParts parts, Size screen) => Column(
  children: [
    parts.header,
    if (parts.video case final video?)
      SizedBox(
        height: parts.flatVideoHeight(screen),
        width: double.infinity,
        child: video,
      ),
    Expanded(child: parts.hostSheets(_panel(parts))),
  ],
);

Widget _landscape(PracticeParts parts, Size screen) => Row(
  children: [
    if (parts.video case final video?)
      SizedBox(
        width: parts.sideColumnWidth(screen),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              SizedBox(height: parts.videoMinSide, child: video),
              Expanded(child: FittedChords(parts: parts)),
            ],
          ),
        ),
      ),
    Expanded(
      child: Column(
        children: [
          parts.header,
          Expanded(child: parts.hostSheets(_landscapePanel(parts, screen))),
        ],
      ),
    ),
  ],
);

Widget _landscapePanel(PracticeParts parts, Size screen) {
  final hasSingleRow = parts.video == null && screen.width >= _singleRowWidth;
  if (!hasSingleRow) return _panel(parts);
  return Column(
    children: [
      Expanded(child: ChordsAboveTimeline(parts: parts)),
      Row(
        children: [
          Expanded(child: parts.pills),
          SizedBox(width: 312, child: _bar(parts)),
        ],
      ),
    ],
  );
}

Widget _panel(PracticeParts parts) => TimelinePanel(
  timeline: ChordsAboveTimeline(parts: parts),
  pills: parts.pills,
  bar: _bar(parts),
);

Widget _bar(PracticeParts parts) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      parts.addMarker,
      parts.skipBack,
      parts.play(64),
      parts.skipForward,
      parts.addChord,
    ],
  ),
);
