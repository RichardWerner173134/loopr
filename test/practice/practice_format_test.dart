import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/practice/practice_format.dart';
import 'package:loopr/timeline/marker_flags.dart';
import 'package:loopr/timeline/timeline_geometry.dart';

import 'fakes.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('de'));

  for (final (start, end, expected) in const [
    (5100, 5900, '0:05,1 – 0:05,9'),
    (59900, 61899, '0:59,9 – 1:01,8'),
    (59999, 60199, '0:59,9 – 1:00,1'),
    (5000, 7000, '0:05 – 0:07'),
    (5900, 65100, '0:05 – 1:05'),
  ]) {
    test('loop from $start to $end ms reads $expected', () {
      final loop = LoopRegion(songId: 1, start: ms(start), end: ms(end));
      expect(loopRange(l10n, loop), expected);
    });
  }

  test('markers are named like their flags in the timeline', () {
    final markers = [
      Marker(id: 7, songId: 1, position: ms(5000)),
      Marker(id: 3, songId: 1, position: ms(20000), name: 'Refrain'),
      Marker(id: 5, songId: 1, position: ms(40000)),
    ];
    final flags = MarkerFlagArranger(
      viewport: TimelineViewport(
        span: (from: Duration.zero, to: ms(60000)),
        duration: ms(60000),
        width: 1000,
        height: 160,
        pixelsPerMicrosecond: 900 / 60000000,
      ),
      layout: const TimelineLayout(160),
      measure: estimateLabelWidth,
    ).arrange(markers);

    expect(flags.map((flag) => flag.label), ['1', 'Refrain', '3']);
    expect(
      [for (final marker in markers) markerLabel(l10n, marker, markers)],
      ['${flags.first.label} · 0:05', 'Refrain', '${flags.last.label} · 0:40'],
    );
  });
}
