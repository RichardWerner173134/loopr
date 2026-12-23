import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/practice/practice_format.dart';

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
}
