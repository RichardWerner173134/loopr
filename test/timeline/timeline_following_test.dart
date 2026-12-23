import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/timeline_geometry.dart';
import 'package:loopr/timeline/timeline_painters.dart';
import 'package:material_ui/material_ui.dart';

import 'practice_timeline_test.dart' show Harness, dragBy, painter, sec;

const centerX = 160.0;
const emptyY = 134.0;
const frame = Duration(milliseconds: 16);
const returnLabel = 'Zum Cursor';

class Playback {
  Playback(this.t, {this.markers = const [], this.loop});

  final WidgetTester t;
  final List<Marker> markers;
  final LoopRegion? loop;
  final h = Harness();
  double seconds = 0;
  double speed = 1;
  int _frames = 0;

  Future<void> show({required bool isPlaying}) =>
      h.pump(t, isPlaying: isPlaying, markers: markers, loop: loop);

  Future<void> start({required double at, int zoomSteps = 3}) async {
    seek(at);
    await show(isPlaying: false);
    for (var i = 0; i < zoomSteps; i++) {
      await t.tap(find.byIcon(Icons.zoom_in));
      await t.pumpAndSettle();
    }
    await show(isPlaying: true);
    await run(1);
  }

  void seek(double to) {
    seconds = to;
    h.position.value = sec(to);
  }

  Future<void> run(double duration, {VoidCallback? onFrame}) async {
    for (var i = 0; i < duration * 1000 / frame.inMilliseconds; i++) {
      seconds += speed * frame.inMilliseconds / 1000;
      if (_frames++ % 5 == 0) h.position.value = sec(seconds);
      await t.pump(frame);
      onFrame?.call();
    }
  }

  Future<void> scrollAway() async {
    await (await dragBy(t, const Offset(60, emptyY), 200)).up();
    await t.pump();
  }

  TimelineViewport get view => painter(t).scene.viewport;

  PlayheadPainter get playheadPainter => t
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((widget) => widget.painter)
      .whereType<PlayheadPainter>()
      .single;

  double get playheadX => view.timeToX(playheadPainter.position.value);

  void expectCentered({double within = 0.5}) =>
      expect(playheadX, closeTo(centerX, within));
}

void main() {
  testWidgets('playhead stays centred while the content moves evenly', (
    t,
  ) async {
    final p = Playback(t);
    await p.start(at: 100);
    var previous = p.view.timeToX(sec(100));
    final expectedStep =
        p.view.pixelsPerMicrosecond * frame.inMicroseconds.toDouble();
    await p.run(
      3,
      onFrame: () {
        p.expectCentered();
        final x = p.view.timeToX(sec(100));
        expect(previous - x, closeTo(expectedStep, expectedStep * 0.25));
        previous = x;
      },
    );
    final shown = p.playheadPainter.position.value;
    expect((shown - sec(p.seconds)).inMilliseconds.abs(), lessThan(100));
  });

  testWidgets('a slower speed moves the content slower', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    p.speed = 0.5;
    await p.run(2);
    final before = p.view.timeToX(sec(100));
    await p.run(2);
    final moved = before - p.view.timeToX(sec(100));
    expect(moved, closeTo(p.view.pixelsPerMicrosecond * 1e6, 3));
    p.expectCentered();
  });

  testWidgets('stays centred at the start and end of the song', (t) async {
    final p = Playback(t);
    await p.start(at: 0);
    p.expectCentered();
    expect(p.view.timeToX(Duration.zero), greaterThan(100));
    p.seek(271);
    await p.run(0.8);
    p.expectCentered();
    expect(p.view.timeToX(sec(272)), lessThan(200));
  });

  testWidgets('whole song never scrolls', (t) async {
    final p = Playback(t);
    await p.start(at: 100, zoomSteps: 0);
    final view = p.view;
    final x = p.playheadX;
    await p.run(5);
    expect(p.view, view);
    expect(p.playheadX, closeTo(x + 5, 0.5));
    await p.scrollAway();
    expect(p.view, view);
    expect(find.text(returnLabel), findsNothing);
  });

  testWidgets('seeks and loop restarts keep the playhead centred', (t) async {
    final p = Playback(
      t,
      loop: LoopRegion(id: 1, songId: 1, start: sec(100), end: sec(103)),
    );
    await p.start(at: 101);
    p.seek(100);
    await p.run(0.2, onFrame: p.expectCentered);
    p.seek(200);
    await p.run(0.2, onFrame: p.expectCentered);
    expect(p.view.shows(sec(200)), isTrue);
  });

  testWidgets('scrolling away lasts until play is pressed', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    await p.scrollAway();
    final view = p.view;
    expect(find.text(returnLabel), findsOneWidget);

    await p.run(10);
    p.seek(50);
    await p.run(1);
    p.seek(200);
    await p.run(1);
    await t.pump(const Duration(seconds: 5));
    await p.show(isPlaying: true);
    await p.run(1);
    expect(p.view, view);

    await p.show(isPlaying: false);
    await t.pumpAndSettle();
    expect(p.view, view);
    expect(find.text(returnLabel), findsNothing);

    await p.show(isPlaying: true);
    await p.run(0.1);
    expect(p.playheadX, isNot(closeTo(centerX, 5)));
    await p.run(0.4);
    p.expectCentered();
  });

  testWidgets('scrolling while paused also ends with play', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    await p.show(isPlaying: false);
    await t.pumpAndSettle();
    await p.scrollAway();
    expect(p.view.shows(sec(p.seconds)), isFalse);
    await p.show(isPlaying: true);
    await p.run(0.5);
    p.expectCentered();
  });

  testWidgets('return button works without pausing', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    await p.scrollAway();
    await t.tap(find.text(returnLabel));
    await p.run(0.5);
    p.expectCentered();
    expect(find.text(returnLabel), findsNothing);
    await p.run(1, onFrame: p.expectCentered);
  });

  testWidgets('zooming while following keeps the playhead in place', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    final scale = p.view.pixelsPerMicrosecond;
    await t.tap(find.byIcon(Icons.zoom_in));
    await p.run(0.4, onFrame: p.expectCentered);
    expect(p.view.pixelsPerMicrosecond, closeTo(scale * 3, scale * 0.01));

    final one = await t.startGesture(const Offset(200, emptyY), pointer: 1);
    final two = await t.startGesture(const Offset(300, emptyY), pointer: 2);
    for (var i = 0; i < 5; i++) {
      await one.moveBy(const Offset(12, 0));
      await two.moveBy(const Offset(-12, 0));
      await p.run(0.05, onFrame: () => p.expectCentered(within: 1.5));
    }
    expect(p.view.pixelsPerMicrosecond, lessThan(scale * 2.9));
    await one.up();
    await two.moveBy(const Offset(-60, 0));
    await two.up();
    await p.run(0.5, onFrame: p.expectCentered);
    expect(find.text(returnLabel), findsNothing);
  });

  testWidgets('pinching out of the whole song reaches the centre', (t) async {
    final p = Playback(t);
    await p.start(at: 40, zoomSteps: 0);
    final one = await t.startGesture(const Offset(200, emptyY), pointer: 1);
    final two = await t.startGesture(const Offset(240, emptyY), pointer: 2);
    await one.moveBy(const Offset(-60, 0));
    await two.moveBy(const Offset(60, 0));
    await p.run(0.5);
    p.expectCentered();
    await one.up();
    await two.up();
    await p.run(0.5, onFrame: p.expectCentered);
  });

  for (final isPlaying in [false, true]) {
    testWidgets('pinch away from the playhead zooms around the fingers, '
        'playing: $isPlaying', (t) async {
      final p = Playback(t);
      await p.start(at: 100);
      await p.scrollAway();
      await p.show(isPlaying: isPlaying);
      await t.pump();
      final before = p.view;
      final middle = before.xToTime(200);
      final one = await t.startGesture(const Offset(180, emptyY), pointer: 1);
      final two = await t.startGesture(const Offset(220, emptyY), pointer: 2);
      for (var i = 0; i < 40; i++) {
        await one.moveBy(const Offset(-1, 0));
        await two.moveBy(const Offset(1, 0));
      }
      await t.pump();
      expect(
        p.view.pixelsPerMicrosecond,
        greaterThan(before.pixelsPerMicrosecond * 1.3),
      );
      final drift = p.view.timeToX(middle) - 200;
      expect(drift.abs(), lessThan(3));
      await one.up();
      await two.up();
      final after = p.view;
      await p.run(1);
      expect(p.view, after);
    });
  }

  testWidgets('dragging holds the view, then following resumes', (t) async {
    final marker = Marker(id: 1, songId: 1, position: sec(102));
    final p = Playback(t, markers: [marker]);
    await p.start(at: 100);
    final x = p.view.timeToX(marker.position);
    final held = await t.startGesture(Offset(x, 108));
    final view = p.view;
    await p.run(0.3);
    await held.moveBy(const Offset(17, 0));
    await held.moveBy(const Offset(27, 0));
    await p.run(1);
    expect(p.view, view);
    await held.up();
    final moved = p.h.movedMarkers.single.position;
    expect(
      (moved - marker.position).inMilliseconds,
      closeTo(27000 / (view.pixelsPerMicrosecond * 1e6), 2),
    );
    await p.run(0.5);
    p.expectCentered();
  });

  testWidgets('following rebuilds no widget per frame', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    p.seek(100.05);
    await p.run(0.2);
    final before = painter(t);
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    try {
      await p.run(0.5);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    expect(rebuilt, isEmpty);
    expect(identical(painter(t), before), isTrue);
  });

  testWidgets('no frames are drawn while the position stands still', (t) async {
    final p = Playback(t);
    await p.start(at: 100);
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    expect(p.playheadPainter.position.value, p.h.position.value);
    p.expectCentered();
  });

  testWidgets('paused seeks reveal the playhead unless scrolled away', (
    t,
  ) async {
    final p = Playback(t);
    await p.start(at: 100);
    await p.show(isPlaying: false);
    await t.pumpAndSettle();
    p.seek(200);
    await t.pumpAndSettle();
    p.expectCentered();
    await p.scrollAway();
    final view = p.view;
    p.seek(20);
    await t.pumpAndSettle();
    expect(p.view, view);
  });

  testWidgets('semantics follow the moving content', (t) async {
    final semantics = t.ensureSemantics();
    final p = Playback(
      t,
      markers: [Marker(id: 1, songId: 1, position: sec(103))],
    );
    await p.start(at: 100);
    final target = find.semantics.byLabel('Marke bei 1:43');
    final before = target.evaluate().single.rect;
    await p.run(1.5);
    expect(target.evaluate().single.rect, isNot(before));
    semantics.dispose();
  });
}
