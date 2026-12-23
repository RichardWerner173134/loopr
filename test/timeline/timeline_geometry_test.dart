import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/chord_lookup.dart';
import 'package:loopr/timeline/timeline_geometry.dart';
import 'package:loopr/timeline/timeline_input.dart';
import 'package:loopr/timeline/timeline_scene.dart';

Duration ms(int n) => Duration(milliseconds: n);
const song = Duration(seconds: 272);

Marker marker(int id, int at, [String? name]) =>
    Marker(id: id, songId: 1, position: ms(at), name: name);
ChordEvent chord(int id, int at, [String root = 'C']) => ChordEvent(
  id: id,
  songId: 1,
  position: ms(at),
  chord: ChordSymbol(root, ChordQuality.major),
);

TimelineViewport rowViewport({
  required Duration from,
  required Duration to,
  bool isLarge = false,
}) => TimelineViewport(
  span: (from: from, to: to),
  duration: song,
  width: 320,
  height: isLarge ? 152 : 58,
  focusHeight: 152,
  emphasis: isLarge ? 1 : 0,
  pixelsPerMicrosecond: 253 / (to - from).inMicroseconds,
);

void main() {
  group('row viewport', () {
    final row = rowViewport(from: ms(20000), to: ms(40000));

    test('the row spans the width between the insets', () {
      expect(row.timeToX(ms(20000)), 52);
      expect(row.timeToX(ms(40000)), closeTo(305, 1e-6));
      expect(row.xToTime(178.5), ms(30000));
    });

    test('x outside the row clamps', () {
      expect(row.xToTime(-50), ms(20000));
      expect(row.xToTime(999), ms(40000));
    });
  });

  group('loop edges', () {
    final loop = LoopRegion(songId: 1, start: ms(1000), end: ms(5000));
    LoopRegion move(int to, {required bool isStart}) =>
        moveLoopEdge(loop, ms(to), ms(10000), isStart: isStart);

    test('stay ordered with the minimum length', () {
      expect(move(9000, isStart: true).start, ms(4800));
      expect(move(0, isStart: false).end, ms(1200));
    });

    test('stay inside the song', () {
      expect(move(-500, isStart: true).start, Duration.zero);
      expect(move(99999, isStart: false).end, ms(10000));
    });
  });

  group('hit test at one dp per second', () {
    TimelineScene scene({
      List<Marker> markers = const [],
      List<ChordEvent> chords = const [],
      LoopRegion? loop,
      bool isLarge = false,
    }) => TimelineScene(
      viewport: TimelineViewport(
        span: (from: Duration.zero, to: song),
        duration: song,
        width: 340,
        height: isLarge ? 152 : 58,
        focusHeight: 152,
        emphasis: isLarge ? 1 : 0,
        pixelsPerMicrosecond: 1e-6,
      ),
      markers: markers,
      chords: chords,
      loop: loop,
    );
    TimelineTarget? below(TimelineScene s, double x) =>
        s.hit(Offset(x, s.layout.lineY + 12));
    TimelineTarget? above(TimelineScene s, double x) =>
        s.hit(Offset(x, s.layout.lineY - 8));

    for (final isLarge in [false, true]) {
      test('touch areas have 48 dp inside the row, large: $isLarge', () {
        final s = scene(
          isLarge: isLarge,
          markers: [marker(1, 100000)],
          chords: [chord(1, 100000)],
          loop: LoopRegion(songId: 1, start: ms(150000), end: ms(200000)),
        );
        for (final area in [
          s.chordTouchArea(0),
          for (final sign in s.signs) s.signTouchArea(sign),
        ]) {
          expect(area.width, greaterThanOrEqualTo(48));
          expect(area.height, greaterThanOrEqualTo(48));
          expect(area.top, greaterThanOrEqualTo(0));
          expect(area.bottom, lessThanOrEqualTo(s.layout.height));
        }
      });
    }

    test('chords win above the line, markers below', () {
      final s = scene(markers: [marker(1, 100000)], chords: [chord(1, 100000)]);
      expect(above(s, 155), isA<ChordTarget>());
      expect(below(s, 155), isA<MarkerTarget>());
      expect(below(s, 130), isA<MarkerTarget>());
      expect(above(s, 230), isNull);
      expect(above(scene(markers: s.markers), 155), isA<MarkerTarget>());
    });

    test('the nearest sign wins, a handle wins a tie', () {
      final s = scene(
        markers: [marker(1, 110000)],
        loop: LoopRegion(songId: 1, start: ms(100000), end: ms(200000)),
      );
      expect(below(s, 140), isA<LoopHandleTarget>());
      expect(below(s, 163), isA<MarkerTarget>());
      expect(below(s, 154), isA<LoopHandleTarget>());
    });

    test('both handles of a tiny loop are reachable', () {
      final s = scene(
        loop: LoopRegion(songId: 1, start: ms(100000), end: ms(100200)),
      );
      final start = below(s, 140)! as LoopHandleTarget;
      final end = below(s, 165)! as LoopHandleTarget;
      expect((start.isStart, end.isStart), (true, false));
    });

    test('handles stay clear of the row time and the screen edge', () {
      final s = scene(
        loop: LoopRegion(songId: 1, start: Duration.zero, end: song),
      );
      expect(s.signs.first.symbol.left, greaterThanOrEqualTo(44));
      expect(s.signs.last.symbol.right, lessThanOrEqualTo(340));
    });

    test('signs show the name or the number in time order', () {
      final s = scene(
        markers: [
          marker(1, 200000),
          marker(2, 20000),
          marker(3, 100000, 'Solo'),
        ],
      );
      expect(s.signs.map((sign) => sign.label), ['1', 'Solo', '3']);
    });

    test('free loop ends show their time, bound ones the marker', () {
      final s = scene(
        markers: [marker(4, 100000, 'Solo')],
        loop: LoopRegion(
          songId: 1,
          start: ms(100000),
          end: ms(200000),
          startMarkerId: 4,
        ),
      );
      expect(s.signs.map((sign) => sign.label), ['Solo', '3:20']);
      expect(s.signs.map((sign) => sign.isHandle), [true, true]);
    });

    test('crowded labels give way instead of overlapping', () {
      final s = scene(
        markers: [
          for (final (i, at) in [100, 112, 145, 180, 230].indexed)
            marker(i, at * 1000, i == 3 ? 'Refrain' : null),
        ],
      );
      expect(s.signs.map((sign) => sign.label), ['1', '2', '3', '4', '5']);
      for (var i = 1; i < s.signs.length; i++) {
        expect(s.signs[i].left, greaterThanOrEqualTo(s.signs[i - 1].right));
      }
    });

    test('a name at the end of the song hangs to the left', () {
      final sign = scene(markers: [marker(1, 270000, 'Outro')]).signs.single;
      expect(sign.label, 'Outro');
      expect(sign.right, sign.symbol.right);
    });

    test('crowded chords can be tapped but not dragged', () {
      final s = scene(chords: [chord(1, 100000), chord(2, 110000)]);
      expect((above(s, 155)! as ChordTarget).chord.id, 1);
      expect((above(s, 165)! as ChordTarget).chord.id, 2);
      expect(s.hitForDrag(const Offset(165, 19)), isNull);
      expect(
        scene(chords: [chord(1, 0)]).hitForDrag(const Offset(60, 19)),
        isNotNull,
      );
    });
  });

  test('the typical chord length ignores single long pauses', () {
    expect(typicalChordSeconds(const []), double.infinity);
    expect(
      typicalChordSeconds([
        for (final at in [0, 60000, 62000, 64000]) chord(at, at),
      ]),
      2,
    );
  });

  test('ruler labels keep their distance', () {
    for (final scale in [1e-9, 1e-6, 1e-5, 5e-4]) {
      expect(rulerStep(scale).inMicroseconds * scale, greaterThanOrEqualTo(64));
    }
  });

  test('formats times', () {
    expect(formatTime(ms(65999)), '1:05');
    expect(formatTime(const Duration(hours: 1, seconds: 5)), '1:00:05');
  });

  test('chord lookup finds current and next in unsorted events', () {
    final lookup = ChordLookup([chord(2, 2000, 'G'), chord(1, 1000)]);
    (String?, String?) rootsAt(int time) {
      final chords = lookup.at(ms(time));
      return (chords.current?.root, chords.next?.root);
    }

    expect(rootsAt(0), (null, 'C'));
    expect(rootsAt(1000), ('C', 'G'));
    expect(rootsAt(1999), ('C', 'G'));
    expect(rootsAt(2000), ('G', null));
    expect(ChordLookup(const []).at(ms(5)), (current: null, next: null));
  });
}
