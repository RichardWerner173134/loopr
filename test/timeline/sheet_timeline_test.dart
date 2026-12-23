import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:loopr/timeline/sheet_viewport.dart';
import 'package:loopr/timeline/timeline_geometry.dart';
import 'package:loopr/timeline/timeline_painters.dart';
import 'package:material_ui/material_ui.dart';

import 'practice_timeline_test.dart' show painter, sec;

const controlsHeight = 48.0;
const frame = Duration(milliseconds: 16);
const returnLabel = 'Zum Cursor';
const song = Duration(minutes: 4);

class Sheet {
  Sheet(this.t, {this.markers = const [], this.chords = const [], this.loop});

  final WidgetTester t;
  List<Marker> markers;
  List<ChordEvent> chords;
  LoopRegion? loop;
  final position = ValueNotifier(Duration.zero);
  final seeks = <Duration>[];
  final movedMarkers = <Marker>[];
  final pressedMarkers = <Marker>[];
  final movedChords = <ChordEvent>[];
  final pressedChords = <ChordEvent>[];
  final loops = <LoopRegion>[];
  int _frames = 0;
  double seconds = 0;

  Future<void> show({
    bool isPlaying = false,
    Size size = const Size(360, 448),
    Duration duration = song,
  }) => t.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: size,
          child: Material(
            child: SheetTimeline(
              duration: duration,
              position: position,
              isPlaying: isPlaying,
              markers: markers,
              chords: chords,
              activeLoop: loop,
              onSeek: seeks.add,
              onMarkerMoved: movedMarkers.add,
              onMarkerLongPress: pressedMarkers.add,
              onLoopChanged: loops.add,
              onChordMoved: movedChords.add,
              onChordLongPress: pressedChords.add,
            ),
          ),
        ),
      ),
    ),
  );

  void seek(double to) {
    seconds = to;
    position.value = sec(to);
  }

  Future<void> run(double duration, {VoidCallback? onFrame}) async {
    for (var i = 0; i < duration * 1000 / frame.inMilliseconds; i++) {
      seconds += frame.inMilliseconds / 1000;
      if (_frames++ % 5 == 0) position.value = sec(seconds);
      await t.pump(frame);
      onFrame?.call();
    }
  }

  SheetViewport get view => painter(t).view.value as SheetViewport;

  Offset _inRow(Duration time, double Function(TimelineLayout layout) y) {
    final row = view.rowOf(time);
    return Offset(
      row.viewport.timeToX(time),
      controlsHeight + row.top + y(TimelineLayout(row.height)),
    );
  }

  Offset flagAt(Duration time) => _inRow(time, (layout) => layout.markerFlagY);
  Offset barAt(Duration time) => _inRow(time, (layout) => layout.handleY);
  Offset chordAt(Duration time) => _inRow(time, (_) => 24);

  Future<TestGesture> drag(Offset from, Offset by) async {
    final gesture = await t.startGesture(from);
    await gesture.moveBy(const Offset(17, 0));
    await gesture.moveBy(by);
    await t.pump();
    return gesture;
  }

  Future<void> scrollBy(double dy) async {
    final gesture = await t.startGesture(barAt(sec(12)));
    await gesture.moveBy(Offset(0, dy.sign * 17));
    await gesture.moveBy(Offset(0, dy));
    await t.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await t.pumpAndSettle();
  }
}

final refrain = Marker(id: 1, songId: 1, position: sec(8), name: 'Refrain');
final chord = ChordEvent(
  id: 7,
  songId: 1,
  position: sec(28),
  chord: const ChordSymbol('A', ChordQuality.minor),
);

void main() {
  testWidgets('taps seek in every row', (t) async {
    final s = Sheet(t, markers: [refrain], chords: [chord]);
    await s.show();
    await t.tapAt(s.barAt(sec(50)));
    await t.tapAt(s.flagAt(refrain.position) + const Offset(10, 0));
    await t.tapAt(s.chordAt(chord.position) + const Offset(10, 0));
    expect(s.seeks.first.inMilliseconds, closeTo(50000, 2));
    expect(s.seeks.skip(1), [refrain.position, chord.position]);
  });

  testWidgets('long press reports markers and chords', (t) async {
    final s = Sheet(t, markers: [refrain], chords: [chord]);
    await s.show();
    await t.longPressAt(s.flagAt(refrain.position));
    await t.longPressAt(s.chordAt(chord.position) + const Offset(10, 0));
    expect(s.pressedMarkers, [refrain]);
    expect(s.pressedChords, [chord]);
    expect(s.seeks, isEmpty);
  });

  testWidgets('markers and chords can be dragged into another row', (t) async {
    final s = Sheet(t, markers: [refrain], chords: [chord]);
    await s.show();
    final scroll = s.view.scrollY;
    final rowHeight = s.view.rowHeight;
    final marker = await s.drag(
      s.flagAt(refrain.position),
      Offset(0, rowHeight),
    );
    expect(s.movedMarkers, isEmpty);
    final shown = painter(t).scenes[1].flags.single.marker.position;
    expect(shown.inMilliseconds, closeTo(28000, 60));
    await marker.up();
    final chordDrag = await s.drag(
      s.chordAt(chord.position) + const Offset(10, 0),
      Offset(0, -rowHeight),
    );
    await chordDrag.up();
    expect(s.movedMarkers.single.position.inMilliseconds, closeTo(28000, 60));
    expect(s.movedChords.single.position.inMilliseconds, closeTo(8000, 60));
    expect(s.view.scrollY, scroll);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a loop spans rows with one grip on each end', (t) async {
    final s = Sheet(
      t,
      loop: LoopRegion(id: 1, songId: 1, start: sec(10), end: sec(50)),
    );
    await s.show();
    final [first, middle, last] = painter(t).scenes;
    bool a(TimelineScene scene) => scene.showsLoopEdge(isStart: true);
    bool b(TimelineScene scene) => scene.showsLoopEdge(isStart: false);
    expect([a(first), a(middle), a(last)], [true, false, false]);
    expect([b(first), b(middle), b(last)], [false, false, true]);
    expect(middle.viewport.leftOf(sec(10)), 0);
    expect(middle.viewport.rightOf(sec(50)), 360);

    final end = s.barAt(sec(50)) + const Offset(11, 0);
    await (await s.drag(end, Offset(0, -s.view.rowHeight))).up();
    expect(s.loops.single.end.inMilliseconds, closeTo(30000, 60));
    expect(s.loops.single.start, sec(10));
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('scrolls vertically on empty space only', (t) async {
    final s = Sheet(t, markers: [refrain]);
    await s.show();
    await s.scrollBy(-200);
    expect(s.view.scrollY, closeTo(200, 1));
    expect(s.movedMarkers, isEmpty);
    expect(s.seeks, isEmpty);
  });

  testWidgets(
    'playhead runs through rows, the view moves only at a row change',
    (t) async {
      final s = Sheet(t);
      await s.show();
      s.seek(30);
      await s.show(isPlaying: true);
      await s.run(1);
      final before = s.view;
      await s.run(8.5, onFrame: () => expect(s.view, before));
      await s.run(1.5);
      expect(s.view.scrollY, closeTo(2 * s.view.rowHeight, 0.5));
      final settled = s.view;
      await s.run(3, onFrame: () => expect(s.view, settled));
    },
  );

  testWidgets('scrolling away lasts until play or the return button', (
    t,
  ) async {
    final s = Sheet(t);
    await s.show();
    s.seek(5);
    await s.show(isPlaying: true);
    await s.run(0.5);
    await s.scrollBy(-600);
    final away = s.view;
    expect(find.text(returnLabel), findsOneWidget);
    await s.run(3);
    s.seek(2);
    await s.run(1);
    expect(s.view, away);

    await t.tap(find.text(returnLabel));
    await s.run(0.6);
    expect(s.view.scrollY, 0);
    expect(find.text(returnLabel), findsNothing);

    await s.scrollBy(-600);
    await s.show();
    await t.pumpAndSettle();
    expect(s.view.scrollY, greaterThan(300));
    await s.show(isPlaying: true);
    await s.run(0.6);
    expect(s.view.scrollY, 0);
  });

  testWidgets('holding a drag keeps the rows still while playing', (t) async {
    final s = Sheet(t, markers: [refrain]);
    await s.show();
    s.seek(38);
    await s.show(isPlaying: true);
    await s.run(0.3);
    final before = s.view;
    final gesture = await s.drag(
      s.flagAt(refrain.position),
      const Offset(20, 0),
    );
    await s.run(3);
    expect(s.view, before);
    await gesture.up();
    await s.run(0.6);
    expect(s.view.showsRowOf(sec(s.seconds)), isTrue);
    expect(s.view, isNot(before));
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('zoom changes the seconds per row', (t) async {
    final s = Sheet(t);
    await s.show();
    expect(s.view.rowSeconds, 20);
    await t.tap(find.byIcon(Icons.zoom_in));
    await t.pump();
    expect(s.view.rowSeconds, 15);
    await t.tap(find.text('Ganzer Song'));
    await t.pump();
    expect(s.view.rowSeconds, 80);
    expect(find.text('Ganzer Song'), findsNothing);

    final one = await t.startGesture(const Offset(140, 120), pointer: 1);
    final two = await t.startGesture(const Offset(220, 120), pointer: 2);
    for (var i = 0; i < 40; i++) {
      await one.moveBy(const Offset(-1, 0));
      await two.moveBy(const Offset(1, 0));
    }
    await t.pump();
    expect(s.view.rowSeconds, inInclusiveRange(38, 60));
    await one.up();
    final zoomed = s.view;
    await two.moveBy(const Offset(0, -80));
    await two.up();
    await t.pumpAndSettle();
    expect(s.view, zoomed);
    expect(s.seeks, isEmpty);
  });

  testWidgets('playing rebuilds no widget per frame and rests when silent', (
    t,
  ) async {
    final s = Sheet(t);
    await s.show();
    s.seek(5.05);
    await s.show(isPlaying: true);
    await s.run(0.2);
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    try {
      await s.run(0.5);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    expect(rebuilt, isEmpty);
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('only visible rows are arranged', (t) async {
    final s = Sheet(t);
    await s.show();
    await s.scrollBy(-200);
    expect(s.view.rowCount, 12);
    expect(painter(t).scenes.length, inInclusiveRange(3, 4));
  });

  testWidgets('semantics sit on their rows', (t) async {
    final semantics = t.ensureSemantics();
    final s = Sheet(t, chords: [chord]);
    await s.show();
    final node = find.semantics.byLabel('Akkord Am bei 0:28').evaluate().single;
    expect(node.rect.top, closeTo(s.view.rowHeight, 1));
    semantics.dispose();
  });

  for (final size in const [
    Size(320, 160),
    Size(320, 300),
    Size(360, 548),
    Size(800, 250),
  ]) {
    testWidgets('fits $size with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final s = Sheet(t, markers: [refrain], chords: [chord]);
      await s.show(size: size, duration: Duration.zero);
      expect(t.takeException(), isNull);
      await s.show(size: size);
      s.seek(200);
      await t.pumpAndSettle();
      expect(s.view.showsRowOf(sec(200)), isTrue);
      expect(t.takeException(), isNull);
      expect(find.byType(CustomPaint), findsWidgets);
      expect(painter(t), isA<TimelinePainter>());
    });
  }
}
