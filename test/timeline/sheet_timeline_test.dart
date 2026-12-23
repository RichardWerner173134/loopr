import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/timeline/timeline_scene.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:loopr/timeline/timeline_painter.dart';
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
    final oneRow = s.rowsBetween(refrain.position, chord.position);
    final marker = await s.drag(s.flagAt(refrain.position), Offset(0, oneRow));
    expect(s.movedMarkers, isEmpty);
    final shown = painter(t).scenes[1].signs.single.target.position;
    expect(shown.inMilliseconds, closeTo(28000, 60));
    await marker.up();
    final chordDrag = await s.drag(
      s.chordAt(chord.position) + const Offset(10, 0),
      Offset(0, -oneRow),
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
    final [first, middle, last, ...] = painter(t).scenes;
    List<String> labels(TimelineScene scene) => [
      for (final sign in scene.signs) sign.label,
    ];
    expect(
      [labels(first), labels(middle), labels(last)],
      [
        ['0:10'],
        isEmpty,
        ['0:50'],
      ],
    );
    expect(middle.viewport.leftOf(sec(10)), 46);
    expect(middle.viewport.rightOf(sec(50)), 360);

    final end = s.gripAt(sec(50), isStart: false);
    await (await s.drag(end, Offset(0, s.rowsBetween(sec(50), sec(30))))).up();
    expect(s.loops.single.end.inMilliseconds, closeTo(30000, 60));
    expect(s.loops.single.start, sec(10));
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('dragging a marker previews and reports once', (t) async {
    final s = Sheet(t, markers: [refrain]);
    int shownMilliseconds() =>
        painter(t).scenes.first.signs.single.target.position.inMilliseconds;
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
      loop: LoopRegion(id: 3, songId: 1, start: sec(6), end: sec(14)),
    );
    await s.show(duration: sec(20));
    expect(s.view.rowSeconds, 5);
    final start = s.gripAt(sec(6), isStart: true);
    final end = s.gripAt(sec(14), isStart: false);
    for (final (from, dx) in [
      (start, 380.0),
      (end, -380.0),
      (end, 380.0),
      (start, -380.0),
    ]) {
      await s.dragAndExpireDraft(from, dx);
    }
    expect(s.loops.map((l) => (l.start, l.end)), [
      (sec(9.999), sec(14)),
      (sec(6), sec(10)),
      (sec(6), sec(15)),
      (sec(5), sec(14)),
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
          ? before.rowNear(330 - headerHeight).viewport.xToTime(180)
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
      expect(drift, lessThanOrEqualTo(s.view.focusHeight + 1));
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
    await t.tap(find.byIcon(Icons.zoom_in));
    await t.pump();
    await t.tap(find.byTooltip('Ganzer Song'));
    s.seek(78);
    await s.show(isPlaying: true);
    await s.run(0.5);
    final view = s.view;
    expect(view.maxScroll, 0);
    await s.run(3.5);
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
      expect(before.emphasis, {1: 1.0});
      await s.run(8.5, onFrame: () => expect(s.view, before));
      await s.run(1.5, onFrame: () => expect(s.view.scrollY, 0));
      final settled = s.view;
      expect(settled.emphasis, {2: 1.0});
      expect(settled.contentHeight, before.contentHeight);
      await s.run(18, onFrame: () => expect(s.view, settled));
      s.seek(78);
      await s.run(1);
      expect(s.view.scrollY, 0);
      await s.run(2);
      expect(s.view.emphasis, {4: 1.0});
      expect(s.view.scrollY, closeTo(4 * s.view.slimHeight, 0.5));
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
    expect(s.view.rowSeconds, 10);
    await t.tap(find.byTooltip('Ganzer Song'));
    await t.pump();
    expect(s.view.rowSeconds, 60);
    expect(find.byTooltip('Ganzer Song'), findsNothing);

    final one = await t.startGesture(const Offset(140, 120), pointer: 1);
    final two = await t.startGesture(const Offset(220, 120), pointer: 2);
    for (var i = 0; i < 40; i++) {
      await one.moveBy(const Offset(-1, 0));
      await two.moveBy(const Offset(1, 0));
    }
    await t.pump();
    expect(s.view.rowSeconds, inInclusiveRange(25, 45));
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
    expect(painter(t).scenes.length, inInclusiveRange(5, 8));
  });

  testWidgets('semantics sit on their rows', (t) async {
    final semantics = t.ensureSemantics();
    final s = Sheet(t, chords: [chord]);
    await s.show();
    final node = find.semantics.byLabel('Akkord Am bei 0:28').evaluate().single;
    expect(node.rect.top, closeTo(s.view.focusHeight, 1));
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
      await t.tap(find.byIcon(Icons.zoom_out));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('tapping a loop handle jumps to its end', (t) async {
    final s = Sheet(
      t,
      loop: LoopRegion(id: 1, songId: 1, start: sec(6), end: sec(33)),
    );
    await s.show();
    await t.tapAt(s.gripAt(sec(6), isStart: true));
    await t.tapAt(s.gripAt(sec(33), isStart: false));
    expect(s.seeks, [sec(6), sec(33)]);
  });

  testWidgets('the large row changes at once without animations', (t) async {
    final s = Sheet(t);
    await s.show(animates: false);
    s.seek(25);
    await t.pump();
    expect(s.view.emphasis, {1: 1.0});
  });

  testWidgets('touching the rows stops the change until release', (t) async {
    final s = Sheet(t);
    await s.show();
    s.seek(25);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final touch = await t.startGesture(s.barAt(sec(70)));
    final held = s.view;
    expect(held.emphasis, hasLength(2));
    await t.pump(const Duration(seconds: 1));
    expect(s.view, held);
    await touch.up();
    await t.pumpAndSettle();
    expect(s.view.emphasis, {1: 1.0});
  });

  testWidgets('works without a controller, with its own controls', (t) async {
    final position = ValueNotifier(sec(9));
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: SheetTimeline(
            duration: song,
            position: position,
            markers: const [],
            chords: const [],
            activeLoop: null,
            onSeek: (_) {},
            onMarkerMoved: (_) {},
            onMarkerLongPress: (_) {},
            onLoopChanged: (_) {},
            onChordMoved: (_) {},
            onChordLongPress: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('0:09 / 4:00'), findsOneWidget);
    await t.tap(find.byIcon(Icons.zoom_in));
    await t.pump();
    await t.tap(find.text('Ganzer Song'));
    await t.pump();
    expect(painter(t).view.value.isWhole, isTrue);
  });

  testWidgets('unusual content paints in every size', (t) async {
    for (final size in const [Size(320, 240), Size(412, 448), Size(740, 200)]) {
      final s = Sheet(
        t,
        markers: [
          for (var i = 0; i < 12; i++)
            Marker(id: i, songId: 1, position: sec(i * 1.5), name: 'Marke $i'),
        ],
        chords: [
          for (var i = 0; i < 40; i++)
            ChordEvent(
              id: i,
              songId: 1,
              position: sec(i * 0.4),
              chord: chord.chord,
            ),
        ],
        loop: LoopRegion(songId: 1, start: Duration.zero, end: song),
        pending: sec(3),
      );
      await s.show(size: size);
      for (final seconds in [0.0, 3.1, 21.0, 240.0]) {
        s.seek(seconds);
        await t.pump(const Duration(milliseconds: 100));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
}
