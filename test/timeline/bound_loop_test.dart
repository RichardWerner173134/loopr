import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/timeline_geometry.dart';

import 'practice_timeline_test.dart' show Harness, dragBy, painter, sec;

final start = Marker(id: 1, songId: 1, position: sec(100), name: 'Refrain');
final other = Marker(id: 2, songId: 1, position: sec(150));
final bound = LoopRegion(
  id: 3,
  songId: 1,
  start: sec(100),
  end: sec(200),
  startMarkerId: 1,
);

void main() {
  const flag = Offset(130, 109);
  const gripA = Offset(113, 134);

  TimelineScene scene(WidgetTester t) => painter(t).scene;

  testWidgets('dragging the marker previews the loop and reports the marker', (
    t,
  ) async {
    final h = Harness();
    await h.pump(t, markers: [start, other], loop: bound);
    final gesture = await dragBy(t, flag, -40);
    expect(scene(t).loop!.start.inSeconds, 60);
    expect(scene(t).markers.first.position.inSeconds, 60);
    await gesture.up();
    expect(h.movedMarkers.single.position.inSeconds, 60);
    expect(h.loops, isEmpty);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('dragging the grip previews the marker and reports the loop', (
    t,
  ) async {
    final h = Harness();
    await h.pump(t, markers: [start, other], loop: bound);
    final gesture = await dragBy(t, gripA, 20);
    expect(scene(t).loop!.start.inSeconds, 120);
    expect(scene(t).markers.first.position.inSeconds, 120);
    await gesture.up();
    expect(h.loops.single.start.inSeconds, 120);
    expect(h.loops.single.startMarkerId, 1);
    expect(h.movedMarkers, isEmpty);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a stored marker move shows at once, before the loop follows', (
    t,
  ) async {
    final h = Harness();
    final moved = start.copyWith(position: sec(80));
    await h.pump(t, markers: [moved, other], loop: bound);
    expect(scene(t).loop!.start, sec(80));
  });

  test('crossing markers swap the edges', () {
    final crossed = resolveBoundLoop(bound, [
      start.copyWith(position: sec(220)),
    ])!;
    expect((crossed.start, crossed.end), (sec(200), sec(220)));
    expect((crossed.startMarkerId, crossed.endMarkerId), (null, 1));
  });

  testWidgets('the connection is visible and spoken', (t) async {
    final semantics = t.ensureSemantics();
    final h = Harness();
    await h.pump(t, markers: [start, other], loop: bound);
    expect(scene(t).isBoundToLoop(start), isTrue);
    expect(scene(t).isBoundToLoop(other), isFalse);
    final grip = find.semantics.byLabel('Loop-Anfang, mit Marke verbunden');
    final node = grip.evaluate().single;
    node.owner!.performAction(node.id, SemanticsAction.increase);
    expect(h.loops.single.start, sec(100.1));
    semantics.dispose();
  });

  test('flags stay readable next to each other when there is height', () {
    TimelineScene build(double height) => TimelineScene(
      viewport: TimelineViewport.whole(sec(272), 320, height),
      layout: TimelineLayout(height),
      markers: [
        Marker(id: 1, songId: 1, position: sec(100), name: 'Strophe'),
        Marker(id: 2, songId: 1, position: sec(110), name: 'Refrain'),
      ],
      chords: const [],
    );
    final small = build(112).flags;
    final tall = build(300).flags;
    expect(small.first.right, lessThanOrEqualTo(small.last.x));
    expect(tall.first.centerY, lessThan(tall.last.centerY));
    expect(tall.first.width, greaterThan(70));
  });
}
