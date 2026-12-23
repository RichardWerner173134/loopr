import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/loop_edges.dart';
import 'package:loopr/practice/practice_controller.dart';

import 'fakes.dart';

const cMajor = ChordSymbol('C', ChordQuality.major);
const aMinor = ChordSymbol('A', ChordQuality.minor);

void main() {
  late FakePlayer player;
  late FakeRepository repository;
  late PracticeController controller;
  late List<StorageFailure> failures;
  late int tooShortNotices;
  late List<FakePlayer> createdPlayers;

  Future<void> open({bool playing = true}) async {
    createdPlayers = [];
    failures = [];
    tooShortNotices = 0;
    controller = PracticeController(
      song: localSong(),
      repository: repository,
      onStorageFailure: failures.add,
      onLoopTooShort: () => tooShortNotices++,
      playerFactory: (_) {
        if (createdPlayers.isNotEmpty) player = FakePlayer();
        createdPlayers.add(player);
        return player;
      },
    );
    await pumpEventQueue();
    player.becomeReady();
    if (playing) await controller.play();
  }

  Future<int> openWithActiveLoop({int start = 10000, int end = 12000}) async {
    final id = repository.addLoop(start, end);
    await open();
    player.at(start);
    await controller.activateLoop(id);
    player.seeks.clear();
    return id;
  }

  setUp(() {
    player = FakePlayer();
    repository = FakeRepository();
  });

  group('play intent', () {
    test('survives buffering and a loop restart at the song end', () async {
      await openWithActiveLoop(start: 50000, end: 60000);
      final intents = <bool>{};
      controller.addListener(() => intents.add(controller.wantsToPlay));
      player.emit(PlayerStatus.buffering);
      player.emit(PlayerStatus.playing);
      player.at(59990);
      player.emit(PlayerStatus.ended);
      await pumpEventQueue();
      expect(player.state.value.status, PlayerStatus.playing);
      expect(intents, {true});
      controller.dispose();
    });

    test('ends with pause, song end and errors', () async {
      await open();
      expect(controller.wantsToPlay, isTrue);
      await controller.pause();
      expect(controller.wantsToPlay, isFalse);
      for (final status in [PlayerStatus.ended, PlayerStatus.error]) {
        player.emit(PlayerStatus.playing);
        expect(controller.wantsToPlay, isTrue);
        player.emit(status);
        expect(controller.wantsToPlay, isFalse);
      }
      controller.dispose();
    });

    test('follows a pause inside the player view', () async {
      await open();
      player.emit(PlayerStatus.paused);
      expect(controller.wantsToPlay, isFalse);
      controller.dispose();
    });
  });

  group('player', () {
    test('is loaded once and disposed', () async {
      await open();
      expect(player.loads, 1);
      controller.dispose();
      await pumpEventQueue();
      expect(player.disposed, isTrue);
      player.at(500);
      player.emit(PlayerStatus.ended);
    });

    test('retry replaces it and returns to the last position', () async {
      await open();
      final first = player;
      first.at(7000);
      first.emit(PlayerStatus.error, error: PlayerErrorKind.offline);
      await controller.retry();
      expect(createdPlayers, hasLength(2));
      expect(first.disposed, isTrue);
      expect(player.loads, 1);
      expect(player.seeks, [ms(7000)]);
      controller.dispose();
    });

    test('play after the end starts from the beginning', () async {
      await open();
      player.at(60000);
      player.emit(PlayerStatus.ended);
      final playsBefore = player.plays;
      await controller.togglePlay();
      expect(player.seeks, [Duration.zero]);
      expect(player.plays, playsBefore + 1);
      controller.dispose();
    });

    test('skips are clamped to the song', () async {
      await open();
      player.at(2000);
      await controller.skipBack();
      expect(player.seeks.last, Duration.zero);
      player.at(58000);
      await controller.skipForward();
      expect(player.seeks.last, ms(60000));
      controller.dispose();
    });

    test('quick skips add up while a seek is in flight', () async {
      await open();
      player.delaySeeks = true;
      player.at(10000);
      controller.skipForward();
      controller.skipForward();
      expect(player.seeks, [ms(15000), ms(20000)]);
      controller.dispose();
    });
  });

  group('looping', () {
    test('seeks to the start at the end', () async {
      await openWithActiveLoop();
      player.at(11999);
      expect(player.seeks, isEmpty);
      player.at(12000);
      expect(player.seeks, [ms(10000)]);
      await pumpEventQueue();
      player.at(12050);
      expect(player.seeks, [ms(10000), ms(10000)]);
      controller.dispose();
    });

    test('does not repeat a slow seek on late positions', () async {
      await openWithActiveLoop();
      player.delaySeeks = true;
      player.at(12010);
      player.at(12100);
      player.at(12200);
      expect(player.seeks, hasLength(1));
      await player.completeSeek();
      player.at(12300);
      expect(player.seeks, hasLength(1));
      player.at(10020);
      player.at(12000);
      expect(player.seeks, hasLength(2));
      controller.dispose();
    });

    test('waits for the seek although the position landed early', () async {
      await openWithActiveLoop(start: 10000, end: 10200);
      player.delaySeeks = true;
      player.at(10200);
      player.at(10000);
      player.at(10210);
      expect(player.seeks, hasLength(1));
      await player.completeSeek();
      expect(player.seeks, hasLength(2));
      controller.dispose();
    });

    testWidgets('tries again when a seek never lands', (tester) async {
      await tester.runAsync(openWithActiveLoop);
      player.delaySeeks = true;
      player.at(12010);
      await player.completeSeek();
      await tester.pump(PracticeController.landingTimeout);
      expect(player.seeks, hasLength(2));
      await tester.pump(PracticeController.seekTimeout);
      expect(player.seeks, hasLength(3));
      controller.dispose();
    });

    testWidgets('keeps waiting while buffering', (tester) async {
      await tester.runAsync(openWithActiveLoop);
      player.delaySeeks = true;
      player.at(12010);
      await player.completeSeek();
      player.emit(PlayerStatus.buffering);
      await tester.pump(PracticeController.landingTimeout * 3);
      expect(player.seeks, hasLength(1));
      controller.dispose();
    });

    test('does not seek while paused', () async {
      await openWithActiveLoop();
      await controller.pause();
      player.at(13000);
      expect(player.seeks, isEmpty);
      await controller.play();
      expect(player.seeks, [ms(10000)]);
      controller.dispose();
    });

    test('restarts when the song ends', () async {
      await openWithActiveLoop(start: 55000, end: 60000);
      final playsBefore = player.plays;
      player.at(59990);
      player.emit(PlayerStatus.ended);
      await pumpEventQueue();
      expect(player.seeks, [ms(55000)]);
      expect(player.plays, playsBefore + 1);
      controller.dispose();
    });

    test('resumes when the song ends during the loop seek', () async {
      await openWithActiveLoop(start: 55000, end: 60000);
      player.delaySeeks = true;
      player.at(60000);
      player.emit(PlayerStatus.ended);
      expect(player.seeks, hasLength(1));
      final playsBefore = player.plays;
      await player.completeSeek();
      expect(player.seeks, [ms(55000), ms(55000)]);
      await player.completeSeek(landingAt: 55000);
      expect(player.plays, playsBefore + 1);
      expect(player.restartsFromZero, 0);
      controller.dispose();
    });

    test('pausing during the restart keeps it paused', () async {
      await openWithActiveLoop(start: 55000, end: 60000);
      player.delaySeeks = true;
      player.at(60000);
      player.emit(PlayerStatus.ended);
      await controller.pause();
      final playsBefore = player.plays;
      await player.completeSeek(landingAt: 55000);
      expect(player.plays, playsBefore);
      controller.dispose();
    });

    test('song end without a loop just stops', () async {
      await open();
      player.at(60000);
      player.emit(PlayerStatus.ended);
      await pumpEventQueue();
      expect(player.seeks, isEmpty);
      controller.dispose();
    });
  });

  group('user seek with an active loop', () {
    test('inside keeps the loop', () async {
      await openWithActiveLoop();
      await controller.seekByUser(ms(11000));
      expect(controller.activeLoop, isNotNull);
      controller.dispose();
    });

    for (final target in [5000, 12000, 30000]) {
      test('to $target ms outside switches it off', () async {
        await openWithActiveLoop();
        await controller.seekByUser(ms(target));
        expect(controller.activeLoop, isNull);
        expect(controller.loops, hasLength(1));
        player.at(target + 100);
        expect(player.seeks, [ms(target)]);
        controller.dispose();
      });
    }

    test('skip buttons stay inside', () async {
      await openWithActiveLoop();
      player.at(11000);
      await controller.skipBack();
      player.at(11500);
      await controller.skipForward();
      expect(player.seeks, [ms(10000), ms(10000)]);
      expect(controller.activeLoop, isNotNull);
      controller.dispose();
    });

    test('a late position past the end does not undo it', () async {
      await openWithActiveLoop();
      player.delaySeeks = true;
      player.at(11990);
      controller.seekByUser(ms(10500));
      player.at(12010);
      expect(player.seeks, [ms(10500)]);
      await player.completeSeek(landingAt: 10500);
      player.at(12000);
      expect(player.seeks, [ms(10500), ms(10000)]);
      controller.dispose();
    });

    test('replaces a loop seek in flight', () async {
      await openWithActiveLoop();
      player.delaySeeks = true;
      player.at(12000);
      controller.seekByUser(ms(30000));
      await player.completeSeek();
      await player.completeSeek(landingAt: 30000);
      player.at(30100);
      expect(player.seeks, [ms(10000), ms(30000)]);
      controller.dispose();
    });
  });

  group('A/B', () {
    Future<void> tapAt(int first, int second) async {
      player.at(first);
      await controller.tapLoopPoint();
      player.at(second);
      await controller.tapLoopPoint();
      await pumpEventQueue();
    }

    test('stores, activates and jumps to the start', () async {
      await open();
      await tapAt(3000, 8000);
      expect(controller.activeLoop?.start, ms(3000));
      expect(controller.activeLoop?.end, ms(8000));
      expect(controller.pendingLoopStart, isNull);
      expect(repository.loops.rows, hasLength(1));
      expect(player.seeks, [ms(3000)]);
      controller.dispose();
    });

    test('swaps B before A', () async {
      await open();
      await tapAt(8000, 3000);
      expect(controller.activeLoop?.start, ms(3000));
      expect(controller.activeLoop?.end, ms(8000));
      controller.dispose();
    });

    test('extends a loop that is too short', () async {
      await open();
      await tapAt(3000, 3050);
      expect(controller.activeLoop?.end, ms(3200));
      controller.dispose();
    });

    test('extends backwards at the end of the song', () async {
      await open();
      await tapAt(59950, 60000);
      expect(controller.activeLoop?.start, ms(59800));
      expect(controller.activeLoop?.end, ms(60000));
      controller.dispose();
    });

    test('uses the song end when B is tapped after it', () async {
      await open();
      player.at(50000);
      await controller.tapLoopPoint();
      player.emit(PlayerStatus.ended);
      player.at(0);
      await controller.tapLoopPoint();
      expect(controller.activeLoop?.start, ms(50000));
      expect(controller.activeLoop?.end, ms(60000));
      controller.dispose();
    });

    test('A can be cancelled', () async {
      await open();
      await controller.tapLoopPoint();
      controller.cancelLoopStart();
      expect(controller.pendingLoopStart, isNull);
      expect(repository.loops.rows, isEmpty);
      controller.dispose();
    });

    test('a failed save keeps A and reports', () async {
      await open();
      repository.failWrites = true;
      await tapAt(3000, 8000);
      expect(failures, [StorageFailure.save]);
      expect(controller.pendingLoopStart, ms(3000));
      expect(controller.activeLoop, isNull);
      controller.dispose();
    });
  });

  group('editing loops', () {
    test('several loops switch and toggle', () async {
      final first = repository.addLoop(1000, 2000);
      final second = repository.addLoop(5000, 6000);
      await open();
      await controller.activateLoop(first);
      await controller.activateLoop(second);
      expect(controller.activeLoop?.id, second);
      expect(player.seeks, [ms(1000), ms(5000)]);
      await controller.toggleSelectedLoop();
      expect(controller.activeLoop, isNull);
      expect(controller.selectedLoop?.id, second);
      await controller.toggleSelectedLoop();
      expect(controller.activeLoop?.id, second);
      controller.dispose();
    });

    test('fast nudges all count', () async {
      final id = await openWithActiveLoop();
      controller.nudgeLoop(id, LoopEdge.start, later: true);
      controller.nudgeLoop(id, LoopEdge.start, later: true);
      controller.nudgeLoop(id, LoopEdge.end, later: false);
      expect(controller.activeLoop?.start, ms(10100));
      expect(controller.activeLoop?.end, ms(11950));
      await pumpEventQueue();
      expect(repository.loops.rows[id]?.start, ms(10100));
      expect(repository.loops.rows[id]?.end, ms(11950));
      controller.dispose();
    });

    test('nudges respect minimum length and song bounds', () async {
      final short = repository.addLoop(1000, 1200);
      final whole = repository.addLoop(0, 60000);
      await open();
      await controller.nudgeLoop(short, LoopEdge.start, later: true);
      await controller.nudgeLoop(short, LoopEdge.end, later: false);
      await controller.nudgeLoop(whole, LoopEdge.start, later: false);
      await controller.nudgeLoop(whole, LoopEdge.end, later: true);
      expect(controller.loopById(short)?.start, ms(1000));
      expect(controller.loopById(short)?.end, ms(1200));
      expect(controller.loopById(whole)?.start, Duration.zero);
      expect(controller.loopById(whole)?.end, ms(60000));
      controller.dispose();
    });

    test('rename trims and an empty name clears', () async {
      final id = await openWithActiveLoop();
      await controller.renameLoop(id, ' Refrain ');
      expect(repository.loops.rows[id]?.name, 'Refrain');
      await controller.renameLoop(id, ' ');
      expect(repository.loops.rows[id]?.name, isNull);
      controller.dispose();
    });

    test('delete stops looping and undo brings it back', () async {
      final id = await openWithActiveLoop();
      final loop = controller.activeLoop!;
      await controller.deleteLoop(id);
      expect(controller.activeLoop, isNull);
      player.at(12500);
      expect(player.seeks, isEmpty);
      await controller.restoreLoop(loop, activate: true);
      expect(controller.activeLoop?.start, loop.start);
      expect(repository.loops.rows, hasLength(1));
      controller.dispose();
    });

    test('a failed change is rolled back', () async {
      final id = await openWithActiveLoop();
      repository.failWrites = true;
      await controller.nudgeLoop(id, LoopEdge.end, later: true);
      expect(controller.activeLoop?.end, ms(12000));
      expect(failures, [StorageFailure.save]);
      controller.dispose();
    });
  });

  group('selected marker', () {
    Future<Marker> markAt(int position) async {
      player.at(position);
      return (await controller.addMarker())!;
    }

    test('is the last one set and can be jumped back to', () async {
      await open();
      await markAt(5000);
      await markAt(9000);
      player.at(20000);
      await controller.returnToSelectedMarker();
      expect(player.seeks, [ms(9000)]);
      controller.dispose();
    });

    test('defaults to the newest marker of an opened song', () async {
      await repository.saveMarker(Marker(songId: 1, position: ms(8000)));
      await repository.saveMarker(Marker(songId: 1, position: ms(3000)));
      await open();
      expect(controller.selectedMarker?.position, ms(3000));
      controller.dispose();
    });

    test('follows a pick and a tap on a marker in the timeline', () async {
      await open();
      final first = await markAt(5000);
      final second = await markAt(9000);
      controller.selectMarker(first.id!);
      expect(controller.selectedMarker?.id, first.id);
      await controller.seekByUser(ms(9000));
      expect(controller.selectedMarker?.id, second.id);
      controller.dispose();
    });

    test('falls back after deletion and returns with undo', () async {
      await open();
      final first = await markAt(5000);
      final second = await markAt(9000);
      final undo = controller.markerForUndo(second.id!)!;
      await controller.deleteMarker(second.id!);
      expect(controller.selectedMarker?.id, first.id);
      await controller.restoreMarker(undo);
      expect(controller.selectedMarker?.position, ms(9000));
      controller.dispose();
    });

    test('does nothing without markers', () async {
      await open();
      await controller.returnToSelectedMarker();
      expect(player.seeks, isEmpty);
      controller.dispose();
    });

    test('outside the active loop switches the loop off', () async {
      await openWithActiveLoop();
      await repository.saveMarker(Marker(songId: 1, position: ms(1000)));
      await pumpEventQueue();
      await controller.returnToSelectedMarker();
      expect(controller.activeLoop, isNull);
      expect(controller.selectedLoop, isNotNull);
      controller.dispose();
    });
  });

  group('loops bound to markers', () {
    late Marker first;
    late Marker second;

    Future<void> openWithBoundLoop() async {
      await open();
      player.at(10000);
      first = (await controller.addMarker())!;
      player.at(12000);
      second = (await controller.addMarker())!;
      await controller.createLoopFromMarkers(second, first);
      await pumpEventQueue();
      player.seeks.clear();
    }

    test('two markers make an active loop in either order', () async {
      await openWithBoundLoop();
      final loop = controller.activeLoop!;
      expect((loop.start, loop.end), (ms(10000), ms(12000)));
      expect((loop.startMarkerId, loop.endMarkerId), (first.id, second.id));
      controller.dispose();
    });

    test('moving a marker changes the loop at once while playing', () async {
      await openWithBoundLoop();
      player.at(11500);
      controller.moveMarker(second.copyWith(position: ms(11000)));
      expect(controller.activeLoop?.end, ms(11000));
      player.at(11510);
      expect(player.seeks, [ms(10000)]);
      await pumpEventQueue();
      expect(repository.resolvedLoops.single.end, ms(11000));
      controller.dispose();
    });

    test('dragging and nudging a bound edge moves the marker', () async {
      await openWithBoundLoop();
      final loop = controller.activeLoop!;
      await controller.moveLoopEdges(loop.copyWith(end: ms(13000)));
      expect(repository.markers.rows[second.id]?.position, ms(13000));
      controller.nudgeLoop(loop.id!, LoopEdge.start, later: true);
      controller.nudgeLoop(loop.id!, LoopEdge.start, later: true);
      await pumpEventQueue();
      expect(repository.markers.rows[first.id]?.position, ms(10100));
      expect(controller.activeLoop?.start, ms(10100));
      expect(controller.activeLoop?.startMarkerId, first.id);
      controller.dispose();
    });

    test('a detached edge no longer follows its marker', () async {
      await openWithBoundLoop();
      final id = controller.activeLoop!.id!;
      await controller.detachLoopEdge(id, LoopEdge.end);
      await controller.moveMarker(second.copyWith(position: ms(20000)));
      expect(controller.activeLoop?.end, ms(12000));
      await controller.bindLoopEdge(
        id,
        LoopEdge.end,
        controller.markerById(second.id)!,
      );
      expect(controller.activeLoop?.end, ms(20000));
      controller.dispose();
    });

    test('markers that cross swap the edges', () async {
      await openWithBoundLoop();
      await controller.moveMarker(first.copyWith(position: ms(15000)));
      await pumpEventQueue();
      final loop = controller.activeLoop!;
      expect((loop.start, loop.end), (ms(12000), ms(15000)));
      expect((loop.startMarkerId, loop.endMarkerId), (second.id, first.id));
      controller.dispose();
    });

    test('markers that meet switch the loop off with a notice', () async {
      await openWithBoundLoop();
      await controller.moveMarker(second.copyWith(position: ms(10000)));
      await pumpEventQueue();
      expect(controller.activeLoop, isNull);
      expect(tooShortNotices, 1);
      await controller.toggleSelectedLoop();
      expect(controller.activeLoop, isNull);
      expect(tooShortNotices, 2);
      await controller.renameLoop(controller.selectedLoop!.id!, 'Kurz');
      await controller.moveMarker(second.copyWith(position: ms(12000)));
      await controller.toggleSelectedLoop();
      expect(controller.activeLoop?.name, 'Kurz');
      expect(failures, isEmpty);
      controller.dispose();
    });

    test('a pair or an edge that would be too short is refused', () async {
      await openWithBoundLoop();
      await controller.pause();
      player.at(12100);
      final close = (await controller.addMarker())!;
      expect(await controller.createLoopFromMarkers(second, close), isFalse);
      expect(
        await controller.bindLoopEdge(
          controller.activeLoop!.id!,
          LoopEdge.start,
          close,
        ),
        isFalse,
      );
      expect(controller.loops, hasLength(1));
      expect(controller.activeLoop, isNotNull);
      expect(tooShortNotices, 2);
      controller.dispose();
    });

    test('deleting a marker keeps the loop and undo binds it again', () async {
      await openWithBoundLoop();
      await controller.moveMarker(second.copyWith(position: ms(14000)));
      final undo = controller.markerForUndo(second.id!)!;
      controller.deleteMarker(second.id!);
      expect(controller.activeLoop?.end, ms(14000));
      expect(controller.activeLoop?.endMarkerId, isNull);
      await pumpEventQueue();
      expect(repository.resolvedLoops.single.end, ms(14000));
      await controller.restoreMarker(undo);
      await pumpEventQueue();
      final restored = controller.markers.last;
      expect(controller.activeLoop?.endMarkerId, restored.id);
      expect(repository.loops.rows.values.single.endMarkerId, restored.id);
      controller.dispose();
    });

    test('a failed marker deletion keeps the binding', () async {
      await openWithBoundLoop();
      repository.failWrites = true;
      await controller.deleteMarker(second.id!);
      expect(controller.activeLoop?.endMarkerId, second.id);
      expect(controller.markers, hasLength(2));
      controller.dispose();
    });

    test('a loop restored after its marker is gone becomes free', () async {
      await openWithBoundLoop();
      final loop = controller.activeLoop!;
      await controller.deleteLoop(loop.id!);
      await controller.deleteMarker(second.id!);
      await controller.restoreLoop(loop, activate: true);
      expect(controller.activeLoop?.startMarkerId, first.id);
      expect(controller.activeLoop?.endMarkerId, isNull);
      expect(failures, isEmpty);
      controller.dispose();
    });
  });

  group('markers and chords', () {
    test('marker is set, named, moved, deleted and restored', () async {
      await open();
      player.at(4000);
      final marker = (await controller.addMarker())!;
      expect(marker.position, ms(4000));
      await controller.renameMarker(marker.id!, 'Strophe');
      await controller.moveMarker(
        controller.markers.single.copyWith(position: ms(90000)),
      );
      final moved = controller.markers.single;
      final undo = controller.markerForUndo(marker.id!)!;
      expect(moved.position, ms(60000));
      expect(moved.name, 'Strophe');
      await controller.deleteMarker(marker.id!);
      expect(controller.markers, isEmpty);
      await controller.restoreMarker(undo);
      expect(controller.markers.single.name, 'Strophe');
      controller.dispose();
    });

    test('a second marker at the same spot is not added', () async {
      await open();
      player.at(4000);
      final first = await controller.addMarker();
      final second = await controller.addMarker();
      expect(second?.id, first?.id);
      expect(controller.markers, hasLength(1));
      controller.dispose();
    });

    test('marker during a slow seek uses its target', () async {
      await open();
      player.delaySeeks = true;
      controller.seekByUser(ms(20000));
      final marker = await controller.addMarker();
      expect(marker?.position, ms(20000));
      controller.dispose();
    });

    test('chords are sorted and replaced at the same spot', () async {
      await open();
      await controller.addChord(ms(5000), cMajor);
      await controller.addChord(ms(2000), aMinor);
      await controller.addChord(ms(5020), aMinor);
      expect(controller.chords.map((c) => c.position), [ms(2000), ms(5000)]);
      expect(controller.chords.last.chord, aMinor);
      controller.dispose();
    });

    test('undo still works after leaving the screen', () async {
      await open();
      final marker = (await controller.addMarker())!;
      final undo = controller.markerForUndo(marker.id!)!;
      await controller.deleteMarker(marker.id!);
      controller.dispose();
      await controller.restoreMarker(undo);
      expect(repository.markers.rows, hasLength(1));
    });
  });
}
