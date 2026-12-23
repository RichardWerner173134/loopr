import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/timeline_geometry.dart';
import 'package:loopr/timeline/timeline_painters.dart';
import 'package:material_ui/material_ui.dart';

import 'sheet_harness.dart';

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

  testWidgets('dragging a marker previews and reports once', (t) async {
    final s = Sheet(t, markers: [refrain]);
    int shownMilliseconds() =>
        painter(t).scenes.first.flags.single.marker.position.inMilliseconds;
    await s.show();
    final gesture = await s.drag(
      s.flagAt(refrain.position),
      Offset(s.pixelsFor(4), 0),
    );
    expect(s.movedMarkers, isEmpty);
    expect(shownMilliseconds(), closeTo(12000, 1));
    expect(find.textContaining('0:12,'), findsOneWidget);
    await gesture.up();
    await t.pump();
    expect(s.movedMarkers.single.id, refrain.id);
    expect(s.movedMarkers.single.position.inMilliseconds, closeTo(12000, 1));
    expect(s.seeks, isEmpty);
    expect(shownMilliseconds(), closeTo(12000, 1));
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('finished drag yields to the owner', (t) async {
    final s = Sheet(t, markers: [refrain]);
    Duration shown() => painter(t).scenes.first.markers.single.position;
    await s.show();
    await (await s.drag(s.flagAt(sec(8)), const Offset(40, 0))).up();
    s.markers = [refrain.copyWith(position: sec(11))];
    await s.show();
    expect(shown(), sec(11));
    await s.dragAndExpireDraft(s.flagAt(sec(11)), 40);
    expect(shown(), sec(11));
  });

  testWidgets('dragging clamps to the song', (t) async {
    final late = chord.copyWith(position: sec(230));
    final s = Sheet(t, markers: [refrain], chords: [late]);
    await s.show();
    await s.dragAndExpireDraft(s.flagAt(refrain.position), -400);
    s.seek(230);
    await t.pumpAndSettle();
    await s.dragAndExpireDraft(
      s.chordAt(late.position) + const Offset(10, 0),
      900,
    );
    expect(s.movedMarkers.single.position, Duration.zero);
    expect(s.movedChords.single.position, song);
  });

  testWidgets('loop handles keep order, length and bounds', (t) async {
    final s = Sheet(
      t,
      loop: LoopRegion(id: 3, songId: 1, start: sec(5), end: sec(15)),
    );
    await s.show(duration: sec(20));
    final start = s.gripAt(sec(5), isStart: true);
    final end = s.gripAt(sec(15), isStart: false);
    for (final (from, dx) in [
      (start, 380.0),
      (end, -380.0),
      (end, 380.0),
      (start, -380.0),
    ]) {
      await s.dragAndExpireDraft(from, dx);
    }
    final last = s.view.rowOf(sec(15)).viewport.span.to;
    expect(s.loops.map((l) => (l.start, l.end)), [
      (s.view.rowOf(sec(5)).viewport.span.to, sec(15)),
      (sec(5), s.view.rowOf(sec(15)).viewport.span.from),
      (sec(5), last),
      (Duration.zero, sec(15)),
    ]);
  });

  testWidgets('holding a loop handle before dragging still drags', (t) async {
    final s = Sheet(
      t,
      loop: LoopRegion(id: 3, songId: 1, start: sec(5), end: sec(15)),
    );
    await s.show();
    final gesture = await t.startGesture(s.gripAt(sec(5), isStart: true));
    await t.pump(const Duration(seconds: 1));
    await gesture.moveBy(const Offset(17, 0));
    await gesture.moveBy(Offset(s.pixelsFor(2), 0));
    await gesture.up();
    expect(s.loops.single.start.inMilliseconds, closeTo(7000, 1));
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('pinch on a marker zooms and moves nothing', (t) async {
    final s = Sheet(t, markers: [refrain]);
    await s.show();
    final flag = s.flagAt(refrain.position);
    final one = await t.startGesture(flag, pointer: 1);
    final two = await t.startGesture(flag + const Offset(80, 0), pointer: 2);
    await one.moveBy(const Offset(-60, 0));
    await two.moveBy(const Offset(60, 0));
    await t.pump();
    expect(s.view.rowSeconds, lessThan(15));
    await one.up();
    await two.up();
    await t.pumpAndSettle();
    expect(s.movedMarkers, isEmpty);
    expect(s.seeks, isEmpty);
  });

  for (final isAway in [false, true]) {
    testWidgets('pinch while playing keeps the touched music in sight, '
        'scrolled away: $isAway', (t) async {
      final s = Sheet(t);
      await s.show();
      s.seek(5);
      await s.show(isPlaying: true);
      await s.run(0.3);
      if (isAway) await s.scrollBy(-600);
      final before = s.view;
      final fingers = [const Offset(140, 330), const Offset(220, 330)];
      final time = isAway
          ? before.rowNear(330 - controlsHeight).viewport.xToTime(180)
          : sec(s.seconds);
      final top = before.rowOf(time).top;
      final one = await t.startGesture(fingers.first, pointer: 1);
      final two = await t.startGesture(fingers.last, pointer: 2);
      for (var i = 0; i < 40; i++) {
        await one.moveBy(const Offset(-1, 0));
        await two.moveBy(const Offset(1, 0));
      }
      await t.pump();
      expect(s.view.rowSeconds, lessThan(before.rowSeconds * 0.8));
      final drift = (s.view.rowOf(time).top - top).abs();
      expect(drift, lessThanOrEqualTo(s.view.rowHeight + 1));
      await one.up();
      await two.up();
      final after = s.view;
      await s.run(0.5);
      expect(s.view, after);
    });
  }

  testWidgets('position updates repaint only the playhead', (t) async {
    final s = Sheet(t, markers: [refrain], chords: [chord]);
    await s.show();
    final painterBefore = painter(t);
    s.seek(0.4);
    expect(t.renderObject(timelinePaint).debugNeedsPaint, isFalse);
    await t.pump();
    s.seek(9);
    await t.pump();
    expect(identical(painter(t), painterBefore), isTrue);
    expect(find.text('0:09 / 4:00'), findsOneWidget);
  });

  testWidgets('unknown duration is calm and inert', (t) async {
    final s = Sheet(t, markers: [refrain]);
    await s.show(duration: Duration.zero);
    await t.tapAt(const Offset(160, 130));
    await t.longPressAt(const Offset(160, 107));
    expect(s.seeks, isEmpty);
    expect(s.pressedMarkers, isEmpty);
    expect(find.textContaining('sobald der Song geladen'), findsOneWidget);
    await s.show();
    expect(s.view.rowSeconds, 20);
  });

  testWidgets('the whole song never scrolls', (t) async {
    final s = Sheet(t);
    await s.show();
    await t.tap(find.text('Ganzer Song'));
    s.seek(78);
    await s.show(isPlaying: true);
    final view = s.view;
    await s.run(4);
    await s.scrollBy(-200);
    expect(s.view, view);
    expect(find.text(returnLabel), findsNothing);
  });

  testWidgets('seeks and loop restarts while playing are followed', (t) async {
    final s = Sheet(t);
    await s.show();
    await s.show(isPlaying: true);
    for (final seconds in [150.0, 30.0]) {
      s.seek(seconds);
      await s.run(0.7);
      expect(s.view.showsRowOf(sec(seconds)), isTrue);
      expect(
        (s.shownPosition - sec(s.seconds)).inMilliseconds.abs(),
        lessThan(100),
      );
    }
  });

  testWidgets('paused seeks reveal the playhead unless scrolled away', (
    t,
  ) async {
    final s = Sheet(t);
    await s.show();
    s.seek(150);
    await t.pumpAndSettle();
    expect(s.view.showsRowOf(sec(150)), isTrue);
    s.seek(0);
    await t.pumpAndSettle();
    expect(s.view.scrollY, 0);
    await s.scrollBy(-600);
    final away = s.view;
    s.seek(2);
    await t.pumpAndSettle();
    expect(s.view, away);
  });

  testWidgets('semantics name and operate the items', (t) async {
    final semantics = t.ensureSemantics();
    final s = Sheet(
      t,
      markers: [refrain],
      chords: [chord],
      loop: LoopRegion(id: 3, songId: 1, start: sec(5), end: sec(15)),
    );
    void perform(String label, SemanticsAction action) {
      final node = find.semantics.byLabel(label).evaluate().single;
      node.owner!.performAction(node.id, action);
    }

    await s.show();
    perform('Marke Refrain bei 0:08', SemanticsAction.tap);
    perform('Akkord Am bei 0:28', SemanticsAction.longPress);
    perform('Loop-Anfang', SemanticsAction.increase);
    expect(s.seeks, [refrain.position]);
    expect(s.pressedChords, [chord]);
    expect(s.loops.single.start, sec(5.1));
    semantics.dispose();
  });

  testWidgets('semantics follow the scrolled rows', (t) async {
    final semantics = t.ensureSemantics();
    final s = Sheet(t, chords: [chord]);
    await s.show();
    final target = find.semantics.byLabel('Akkord Am bei 0:28');
    final before = target.evaluate().single.rect;
    await s.scrollBy(-80);
    expect(target.evaluate().single.rect.top, closeTo(before.top - 80, 1));
    semantics.dispose();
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
    final painterBefore = painter(t);
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    try {
      await s.run(0.5);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    expect(rebuilt, isEmpty);
    expect(identical(painter(t), painterBefore), isTrue);
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    expect(s.shownPosition, s.position.value);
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
      final s = Sheet(t, markers: [refrain], chords: [chord], pending: sec(20));
      await s.show(size: size, duration: Duration.zero);
      expect(t.takeException(), isNull);
      final notReady = t.getRect(find.textContaining('sobald der Song'));
      expect(notReady.top, greaterThanOrEqualTo(0));
      expect(notReady.bottom, lessThanOrEqualTo(size.height));
      await s.show(size: size);
      s.seek(200);
      await t.pumpAndSettle();
      expect(s.view.showsRowOf(sec(200)), isTrue);
      expect(t.takeException(), isNull);
      expect(painter(t), isA<TimelinePainter>());
      await t.tap(find.byIcon(Icons.zoom_in));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(find.byIcon(Icons.zoom_out_map));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
