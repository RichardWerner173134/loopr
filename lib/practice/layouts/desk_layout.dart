import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../practice_parts.dart';
import 'practice_layout.dart';

const deskLayout = PracticeLayout(
  nameOf: _name,
  icon: Icons.dashboard_outlined,
  portrait: _portrait,
  landscape: _landscape,
);

const _playSize = 88.0;

String _name(AppLocalizations l10n) => l10n.practiceLayoutDesk;

Widget _portrait(PracticeParts parts, Size screen) => Column(
  children: [
    parts.header,
    if (parts.video case final video?)
      SizedBox(
        height: parts.videoMinSide,
        child: Row(
          children: [
            SizedBox(width: parts.videoMinSide, child: video),
            Expanded(child: _chordsOverPlay(parts)),
          ],
        ),
      )
    else
      _chordsBesidePlay(parts),
    Expanded(child: parts.hostSheets(_timelineAndTools(parts))),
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
            if (parts.video case final video?) ...[
              SizedBox(height: parts.videoMinSide, child: video),
              Expanded(child: Center(child: _chordsBesidePlay(parts))),
            ] else
              Expanded(child: _chordsOverPlay(parts)),
          ],
        ),
      ),
    ),
    Expanded(
      child: Column(
        children: [
          parts.header,
          Expanded(child: parts.hostSheets(_timelineAndTools(parts))),
        ],
      ),
    ),
  ],
);

Widget _chordsOverPlay(PracticeParts parts) => Column(
  children: [
    Expanded(child: FittedChords(parts: parts)),
    parts.play(_playSize),
    const SizedBox(height: 8),
  ],
);

Widget _chordsBesidePlay(PracticeParts parts) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  child: SizedBox(
    height: _playSize,
    child: Row(
      children: [
        Expanded(child: FittedChords(parts: parts)),
        parts.play(_playSize),
      ],
    ),
  ),
);

Widget _timelineAndTools(PracticeParts parts) => TimelinePanel(
  timeline: parts.rowTimeline,
  pills: parts.pills,
  bar: Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      parts.skipBack,
      parts.addMarker,
      parts.addChord,
      parts.skipForward,
    ],
  ),
);
