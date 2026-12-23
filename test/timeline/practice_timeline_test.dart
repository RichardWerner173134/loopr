import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/timeline/practice_timeline.dart';
import 'package:loopr/timeline/timeline_painters.dart';
import 'package:material_ui/material_ui.dart';

Duration sec(num n) => Duration(milliseconds: (n * 1000).round());

const songWithOneDpPerSecond = Duration(seconds: 272);
const chordY = 72.0;
const markerY = 108.0;
const barY = 134.0;
const dragSlop = 17.0;

class Harness {
  final position = ValueNotifier(Duration.zero);
  final seeks = <Duration>[];
  final movedMarkers = <Marker>[];
  final pressedMarkers = <Marker>[];
  final loops = <LoopRegion>[];
  final movedChords = <ChordEvent>[];
  final pressedChords = <ChordEvent>[];

  Future<void> pump(
    WidgetTester tester, {
    Duration duration = songWithOneDpPerSecond,
    List<Marker> markers = const [],
    List<ChordEvent> chords = const [],
    LoopRegion? loop,
    Duration? pending,
    Size size = const Size(320, 160),
  }) => tester.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: size,
          child: Material(
            child: PracticeTimeline(
              duration: duration,
              position: position,
              markers: markers,
              chords: chords,
              activeLoop: loop,
              pendingLoopStart: pending,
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
}

final timelinePaint = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is TimelinePainter,
);

TimelinePainter painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(timelinePaint).painter! as TimelinePainter;

Future<TestGesture> dragBy(WidgetTester tester, Offset from, double dx) async {
  final gesture = await tester.startGesture(from);
  await gesture.moveBy(Offset(dx.sign * dragSlop, 0));
  await gesture.moveBy(Offset(dx, 0));
  await tester.pump();
  return gesture;
}

Future<void> dragAndExpireDraft(
  WidgetTester tester,
  Offset from,
  double dx,
) async {
  await (await dragBy(tester, from, dx)).up();
  await tester.pump(const Duration(seconds: 2));
}

final marker = Marker(id: 1, songId: 1, position: sec(100.123), name: 'Solo');
final chord = ChordEvent(
  id: 7,
  songId: 1,
  position: sec(50.5),
  chord: const ChordSymbol('A', ChordQuality.minor),
);
final loop = LoopRegion(id: 3, songId: 1, start: sec(100), end: sec(200));
const gripA = Offset(113, barY);
const gripB = Offset(235, barY);

void main() {
  testWidgets('tap seeks: empty space, marker and chord exactly', (t) async {
    final h = Harness();
    await h.pump(t, markers: [marker], chords: [chord]);
    await t.tapAt(const Offset(224, barY));
    await t.tapAt(const Offset(130, markerY));
    await t.tapAt(const Offset(90, chordY));
    expect(h.seeks, [sec(200), marker.position, chord.position]);
  });

  testWidgets('dragging a marker previews and reports once', (t) async {
    final h = Harness();
    int shownSeconds() => painter(t).scene.markers.single.position.inSeconds;
    await h.pump(t, markers: [marker]);
    final gesture = await dragBy(t, const Offset(124, markerY), 40);
    expect(h.movedMarkers, isEmpty);
    expect(shownSeconds(), 140);
    expect(find.textContaining('2:20,'), findsOneWidget);
    await gesture.up();
    await t.pump();
    expect(h.movedMarkers.single.id, 1);
    expect(h.movedMarkers.single.position.inSeconds, 140);
    expect(h.seeks, isEmpty);
    expect(shownSeconds(), 140);
  });

  testWidgets('finished drag yields to the owner', (t) async {
    final h = Harness();
    Duration shown() => painter(t).scene.markers.single.position;
    await h.pump(t, markers: [marker]);
    await (await dragBy(t, const Offset(124, markerY), 40)).up();
    final stored = marker.copyWith(position: sec(141));
    await h.pump(t, markers: [stored]);
    expect(shown(), sec(141));
    await dragAndExpireDraft(t, const Offset(165, markerY), 40);
    expect(shown(), sec(141));
  });

  testWidgets('dragging clamps to the song', (t) async {
    final h = Harness();
    await h.pump(t, markers: [marker], chords: [chord]);
    await dragAndExpireDraft(t, const Offset(124, markerY), -400);
    await dragAndExpireDraft(t, const Offset(76, chordY), 900);
    expect(h.movedMarkers.single.position, Duration.zero);
    expect(h.movedChords.single.position, songWithOneDpPerSecond);
  });

  testWidgets('long press on marker and chord', (t) async {
    final h = Harness();
    await h.pump(t, markers: [marker], chords: [chord]);
    await t.longPressAt(const Offset(124, markerY));
    await t.longPressAt(const Offset(80, chordY));
    expect(h.pressedMarkers, [marker]);
    expect(h.pressedChords, [chord]);
    expect(h.seeks, isEmpty);
  });

  testWidgets('loop handles keep order, length and bounds', (t) async {
    final h = Harness();
    await h.pump(t, loop: loop);
    await dragAndExpireDraft(t, gripA, 180);
    await dragAndExpireDraft(t, gripB, -180);
    await dragAndExpireDraft(t, gripB, 300);
    await dragAndExpireDraft(t, gripA, -300);
    expect(h.loops.map((l) => (l.start, l.end)), [
      (sec(199.8), sec(200)),
      (sec(100), sec(100.2)),
      (sec(100), songWithOneDpPerSecond),
      (Duration.zero, sec(200)),
    ]);
  });

  testWidgets('holding a loop handle before dragging still drags', (t) async {
    final h = Harness();
    await h.pump(t, loop: loop);
    final gesture = await t.startGesture(gripA);
    await t.pump(const Duration(seconds: 1));
    await gesture.moveBy(const Offset(dragSlop, 0));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.up();
    expect(h.loops.single.start, sec(120));
  });

  testWidgets('pinch on a marker zooms, whole song returns', (t) async {
    final h = Harness();
    await h.pump(t, markers: [marker]);
    expect(find.text('Ganzer Song'), findsNothing);
    final one = await t.startGesture(const Offset(124, markerY), pointer: 1);
    final two = await t.startGesture(const Offset(204, markerY), pointer: 2);
    await one.moveBy(const Offset(-60, 0));
    await two.moveBy(const Offset(60, 0));
    await t.pump();
    expect(painter(t).scene.viewport.isWhole, isFalse);
    await one.up();
    await two.moveBy(const Offset(-40, 0));
    await two.moveBy(const Offset(-40, 0));
    await two.up();
    await t.pumpAndSettle();
    expect(h.movedMarkers, isEmpty);
    expect(h.seeks, isEmpty);
    await t.tap(find.text('Ganzer Song'));
    await t.pumpAndSettle();
    expect(painter(t).scene.viewport.isWhole, isTrue);
  });

  testWidgets('follows the playhead unless just scrolled', (t) async {
    final h = Harness();
    bool shows(num seconds) => painter(t).scene.viewport.shows(sec(seconds));
    h.position.value = sec(100);
    await h.pump(t);
    await t.tap(find.byIcon(Icons.zoom_in));
    await t.pumpAndSettle();
    expect(shows(100), isTrue);

    h.position.value = sec(180);
    await t.pumpAndSettle();
    expect(shows(180), isTrue);

    await (await dragBy(t, const Offset(30, barY), 270)).up();
    await t.pump();
    h.position.value = sec(181);
    await t.pump(const Duration(seconds: 1));
    expect(shows(181), isFalse);

    await t.pump(const Duration(seconds: 5));
    h.position.value = sec(182);
    await t.pumpAndSettle();
    expect(shows(182), isTrue);
  });

  testWidgets('position updates repaint only the playhead', (t) async {
    final h = Harness();
    await h.pump(t, markers: [marker], chords: [chord], loop: loop);
    final painterBefore = painter(t);
    h.position.value = sec(0.4);
    expect(t.renderObject(timelinePaint).debugNeedsPaint, isFalse);
    expect(t.binding.buildOwner!.debugBuilding, isFalse);
    await t.pump();
    h.position.value = sec(9);
    await t.pump();
    expect(identical(painter(t), painterBefore), isTrue);
    expect(find.text('0:09 / 4:32'), findsOneWidget);
  });

  testWidgets('unknown duration is calm and inert', (t) async {
    final h = Harness();
    await h.pump(t, duration: Duration.zero, markers: [marker]);
    await t.tapAt(const Offset(160, barY));
    await t.longPressAt(const Offset(124, markerY));
    expect(h.seeks, isEmpty);
    expect(h.pressedMarkers, isEmpty);
    expect(find.textContaining('sobald der Song geladen'), findsOneWidget);
    await h.pump(t);
    expect(painter(t).scene.viewport.isWhole, isTrue);
  });

  testWidgets('unknown duration fits 320 dp with triple text size', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await Harness().pump(t, duration: Duration.zero);
    expect(t.takeException(), isNull);
    final text = t.getRect(find.textContaining('sobald der Song geladen'));
    expect(text.top, greaterThanOrEqualTo(0));
    expect(text.bottom, lessThanOrEqualTo(160));
  });

  for (final size in const [Size(320, 160), Size(320, 220), Size(800, 200)]) {
    testWidgets('fits $size with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await Harness().pump(
        t,
        size: size,
        markers: [marker],
        chords: [chord],
        pending: sec(20),
      );
      await t.tap(find.byIcon(Icons.zoom_in));
      await t.pumpAndSettle();
      await t.tap(find.text('Ganzer Song'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('semantics name and operate the items', (t) async {
    final semantics = t.ensureSemantics();
    final h = Harness();
    void perform(String label, SemanticsAction action) {
      final node = find.semantics.byLabel(label).evaluate().single;
      node.owner!.performAction(node.id, action);
    }

    await h.pump(t, markers: [marker], chords: [chord], loop: loop);
    perform('Marke Solo bei 1:40', SemanticsAction.tap);
    perform('Akkord Am bei 0:50', SemanticsAction.longPress);
    perform('Loop-Anfang', SemanticsAction.increase);
    expect(h.seeks, [marker.position]);
    expect(h.pressedChords, [chord]);
    expect(h.loops.single.start, sec(100.1));
    semantics.dispose();
  });
}
