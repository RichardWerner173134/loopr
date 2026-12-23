import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/timeline/timeline_geometry.dart';
import 'package:loopr/timeline/timeline_scene.dart';

import 'sheet_harness.dart';

final start = Marker(id: 1, songId: 1, position: sec(8), name: 'Refrain');
final other = Marker(id: 2, songId: 1, position: sec(12));
final bound = LoopRegion(
  id: 3,
  songId: 1,
  start: sec(8),
  end: sec(16),
  startMarkerId: 1,
);

void main() {
  TimelineScene scene(WidgetTester t) => painter(t).scenes.first;

  Sheet sheet(WidgetTester t) => Sheet(t, markers: [start, other], loop: bound);

  void expectBothAt(WidgetTester t, int milliseconds) {
    expect(scene(t).loop!.start.inMilliseconds, closeTo(milliseconds, 1));
    expect(
      scene(t).markers.first.position.inMilliseconds,
      closeTo(milliseconds, 1),
    );
  }

  testWidgets('long press on a bound handle reports its marker', (t) async {
    final s = sheet(t);
    await s.show();
    await t.longPressAt(s.gripAt(bound.start, isStart: true));
    await t.tapAt(s.gripAt(bound.start, isStart: true));
    expect(s.pressedMarkers, [start]);
    expect(s.seeks, [bound.start]);
  });

  testWidgets('dragging the other marker leaves the loop alone', (t) async {
    final s = sheet(t);
    await s.show();
    final gesture = await s.drag(
      s.flagAt(other.position),
      Offset(s.pixelsFor(1), 0),
    );
    expectBothAt(t, 8000);
    await gesture.up();
    expect(s.movedMarkers.single.position.inMilliseconds, closeTo(13000, 1));
    expect(s.loops, isEmpty);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('dragging the grip previews the marker and reports the loop', (
    t,
  ) async {
    final s = sheet(t);
    await s.show();
    final gesture = await s.drag(
      s.gripAt(bound.start, isStart: true),
      Offset(s.pixelsFor(2), 0),
    );
    expectBothAt(t, 10000);
    await gesture.up();
    expect(s.loops.single.start.inMilliseconds, closeTo(10000, 1));
    expect(s.loops.single.startMarkerId, 1);
    expect(s.movedMarkers, isEmpty);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a stored marker move shows at once, before the loop follows', (
    t,
  ) async {
    final s = sheet(t)..markers = [start.copyWith(position: sec(6)), other];
    await s.show();
    expect(scene(t).loop!.start, sec(6));
  });

  test('crossing markers swap the edges', () {
    final crossed = resolveBoundLoop(bound, [
      start.copyWith(position: sec(18)),
    ])!;
    expect((crossed.start, crossed.end), (sec(16), sec(18)));
    expect((crossed.startMarkerId, crossed.endMarkerId), (null, 1));
  });

  testWidgets('the connection is visible and spoken', (t) async {
    final semantics = t.ensureSemantics();
    final s = sheet(t);
    await s.show();
    final [startHandle, plain, endHandle] = scene(t).signs;
    expect((startHandle.marker, startHandle.isHandle), (start, true));
    expect((plain.marker, plain.isHandle), (other, false));
    expect((endHandle.marker, endHandle.isHandle), (null, true));
    final grip = find.semantics.byLabel('Loop-Anfang, mit Marke verbunden');
    final node = grip.evaluate().single;
    node.owner!.performAction(node.id, SemanticsAction.increase);
    expect(s.loops.single.start, sec(8.1));
    semantics.dispose();
  });
}
