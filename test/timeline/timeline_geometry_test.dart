import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/chord_lookup.dart';
import 'package:loopr/timeline/timeline_geometry.dart';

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
  required double height,
}) => TimelineViewport(
  span: (from: from, to: to),
  duration: song,
  width: 320,
  height: height,
  pixelsPerMicrosecond: 272 / (to - from).inMicroseconds,
);

void main() {
  group('row viewport', () {
    final row = rowViewport(from: ms(20000), to: ms(40000), height: 112);

    test('the row spans the width between the insets', () {
      expect(row.timeToX(ms(20000)), 24);
      expect(row.timeToX(ms(40000)), closeTo(296, 1e-6));
      expect(row.xToTime(160), ms(30000));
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
    const layout = TimelineLayout(112);
    TimelineScene scene({
      List<Marker> markers = const [],
      List<ChordEvent> chords = const [],
      LoopRegion? loop,
    }) => TimelineScene(
      viewport: rowViewport(from: Duration.zero, to: song, height: 112),
      markers: markers,
      chords: chords,
      loop: loop,
    );

    test('targets are at least 48 dp', () {
      final s = scene(markers: [marker(1, 100000)], chords: [chord(1, 100000)]);
      expect(s.hit(101, layout.markerFlagY), isA<MarkerTarget>());
      expect(s.hit(147, layout.markerFlagY), isA<MarkerTarget>());
      expect(s.hit(150, layout.markerFlagY), isNull);
      expect(s.hit(113, 20), isA<ChordTarget>());
      expect(s.hit(160, 20), isA<ChordTarget>());
      expect(s.hit(220, 20), isNull);
    });

    test('both grips of a tiny loop are reachable', () {
      final s = scene(
        loop: LoopRegion(songId: 1, start: ms(100000), end: ms(100200)),
      );
      final start = s.hit(115, layout.handleY)! as LoopHandleTarget;
      final end = s.hit(133, layout.handleY)! as LoopHandleTarget;
      expect((start.isStart, end.isStart), (true, false));
    });

    test('flag wins above, grip wins below', () {
      final s = scene(
        markers: [marker(1, 100000)],
        loop: LoopRegion(songId: 1, start: ms(100000), end: ms(200000)),
      );
      expect(s.hit(124, layout.markerFlagY), isA<MarkerTarget>());
      expect(s.hit(118, layout.handleY), isA<LoopHandleTarget>());
    });

    test('nearest marker wins, a name belongs to its marker', () {
      final s = scene(markers: [marker(2, 120000), marker(1, 100000, 'Solo')]);
      int? idAt(double x) =>
          (s.hit(x, layout.markerFlagY)! as MarkerTarget).marker.id;
      expect((idAt(130), idAt(146)), (1, 2));
      final named = scene(markers: [marker(1, 100000, 'Solo')]);
      expect(named.hit(164, layout.markerFlagY), isA<MarkerTarget>());
    });

    test('flags show the name or the number in time order', () {
      final s = scene(
        markers: [
          marker(1, 200000),
          marker(2, 20000),
          marker(3, 100000, 'Solo'),
        ],
      );
      expect(s.flags.map((flag) => flag.label), ['1', 'Solo', '3']);
    });

    test('crowded flags shrink instead of overlapping', () {
      final s = scene(
        markers: [
          for (final (i, at) in [100, 105, 121, 136, 162].indexed)
            marker(i, at * 1000),
        ],
      );
      expect(s.flags.map((flag) => flag.label), ['', '2', '3', '4', '5']);
      for (var i = 1; i < s.flags.length; i++) {
        final gap = s.flags[i].left - s.flags[i - 1].right;
        expect(gap, greaterThan(s.flags[i - 1].isDot ? -4 : 0));
      }
    });

    test('a name at the end of the song hangs to the left', () {
      final flag = scene(markers: [marker(1, 270000, 'Outro')]).flags.single;
      expect(flag.label, 'Outro');
      expect(flag.right, flag.x);
    });

    test('symbols keep their size when the timeline grows', () {
      for (final height in [112.0, 140.0, 165.0]) {
        final layout = TimelineLayout(height);
        expect(layout.trackTop - layout.markerFlagY, 19);
        expect(layout.trackBottom, greaterThan(layout.trackTop + 13));
      }
    });

    test('crowded chords can be tapped but not dragged', () {
      final s = scene(chords: [chord(1, 100000), chord(2, 110000)]);
      expect((s.hit(130, 20)! as ChordTarget).chord.id, 1);
      expect((s.hit(135, 20)! as ChordTarget).chord.id, 2);
      expect(s.hitForDrag(135, 20), isNull);
      expect(scene(chords: [chord(1, 0)]).hitForDrag(30, 20), isNotNull);
    });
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
