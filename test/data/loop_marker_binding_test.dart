import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/domain/models.dart';

typedef _Edges = (int startMs, int endMs, int? startMarkerId, int? endMarkerId);

void main() {
  late DriftSongRepository repository;
  late int songId;

  Future<int> addSong(String videoId) => repository.addSong(
    Song(
      title: videoId,
      source: YouTubeSource(videoId),
      addedAt: DateTime(2026),
    ),
  );

  setUp(() async {
    repository = DriftSongRepository(NativeDatabase.memory());
    songId = await addSong('song');
  });
  tearDown(() => repository.close());

  Future<int> saveMarker(int ms, {int? id, int? song}) => repository.saveMarker(
    Marker(
      id: id,
      songId: song ?? songId,
      position: Duration(milliseconds: ms),
    ),
  );

  Future<int> saveLoop({
    int? id,
    int startMs = 0,
    int endMs = 0,
    int? startMarkerId,
    int? endMarkerId,
  }) => repository.saveLoop(
    LoopRegion(
      id: id,
      songId: songId,
      start: Duration(milliseconds: startMs),
      end: Duration(milliseconds: endMs),
      startMarkerId: startMarkerId,
      endMarkerId: endMarkerId,
    ),
  );

  _Edges edges(LoopRegion loop) => (
    loop.start.inMilliseconds,
    loop.end.inMilliseconds,
    loop.startMarkerId,
    loop.endMarkerId,
  );

  Future<List<LoopRegion>> loops() => repository.watchLoops(songId).first;
  Future<_Edges> onlyLoop() async => edges((await loops()).single);

  test('bound edges take their time from the marker', () async {
    final a = await saveMarker(1001);
    final b = await saveMarker(5005);
    await saveLoop(startMs: 9000, endMs: 10, startMarkerId: a, endMarkerId: b);
    expect(await onlyLoop(), (1001, 5005, a, b));
  });

  test('moving a marker moves every loop bound to it', () async {
    final a = await saveMarker(1000);
    await saveLoop(endMs: 5000, startMarkerId: a);
    await saveLoop(startMs: 500, endMarkerId: a);
    final emissions = StreamIterator(repository.watchLoops(songId));
    await emissions.moveNext();
    await saveMarker(2000, id: a);
    await emissions.moveNext();
    expect(emissions.current.map(edges), [
      (500, 2000, null, a),
      (2000, 5000, a, null),
    ]);
    await emissions.cancel();
  });

  test('loops are sorted by their resolved start', () async {
    final a = await saveMarker(1000);
    final bound = await saveLoop(endMs: 9000, startMarkerId: a);
    final free = await saveLoop(startMs: 2000, endMs: 3000);
    expect((await loops()).map((l) => l.id), [bound, free]);
    await saveMarker(4000, id: a);
    expect((await loops()).map((l) => l.id), [free, bound]);
  });

  test('crossing markers swap edges and ids, and swap back', () async {
    final a = await saveMarker(1000);
    final b = await saveMarker(2000);
    await saveLoop(startMarkerId: a, endMarkerId: b);
    await saveMarker(3000, id: a);
    expect(await onlyLoop(), (2000, 3000, b, a));
    await saveMarker(1000, id: a);
    expect(await onlyLoop(), (1000, 2000, a, b));
  });

  test('a marker crossing a free edge swaps with it', () async {
    final a = await saveMarker(1000);
    await saveLoop(endMs: 2000, startMarkerId: a);
    await saveMarker(3000, id: a);
    expect(await onlyLoop(), (2000, 3000, null, a));
  });

  test('a crossed loop can be saved as emitted', () async {
    final a = await saveMarker(3000);
    final b = await saveMarker(2000);
    await saveLoop(startMarkerId: a, endMarkerId: b);
    final crossed = (await loops()).single;
    await repository.saveLoop(crossed.copyWith(name: () => 'Solo'));
    expect((await loops()).single.name, 'Solo');
    expect(await onlyLoop(), (2000, 3000, b, a));
  });

  test('equal markers keep an empty loop that can grow again', () async {
    final a = await saveMarker(1000);
    final b = await saveMarker(1000);
    await saveLoop(startMarkerId: a, endMarkerId: b);
    expect(await onlyLoop(), (1000, 1000, a, b));
    await saveMarker(4000, id: b);
    expect(await onlyLoop(), (1000, 4000, a, b));
  });

  test('rejects missing markers and markers of another song', () async {
    final other = await addSong('other');
    final foreign = await saveMarker(1000, song: other);
    for (final markerId in [foreign, 999]) {
      await expectLater(
        saveLoop(endMs: 5000, startMarkerId: markerId),
        throwsArgumentError,
      );
      await expectLater(saveLoop(endMarkerId: markerId), throwsArgumentError);
    }
    expect(await loops(), isEmpty);
  });

  test('a bound edge can become free again', () async {
    final a = await saveMarker(1000);
    final id = await saveLoop(endMs: 5000, startMarkerId: a);
    await saveLoop(id: id, startMs: 1500, endMs: 5000);
    await saveMarker(3000, id: a);
    expect(await onlyLoop(), (1500, 5000, null, null));
  });

  test('deleting a marker frees its edges at its last place', () async {
    final a = await saveMarker(1000);
    final b = await saveMarker(5000);
    await saveLoop(startMarkerId: a, endMarkerId: b);
    await saveMarker(2000, id: a);
    final emissions = <_Edges>[];
    final subscription = repository
        .watchLoops(songId)
        .listen((loops) => emissions.add(edges(loops.single)));
    await pumpEventQueue();
    await repository.deleteMarker(a);
    await pumpEventQueue();
    expect(emissions, [(2000, 5000, a, b), (2000, 5000, null, b)]);
    await subscription.cancel();
  });

  test('deleting both markers of a crossed or empty loop keeps it', () async {
    for (final (startMs, endMs) in [(3000, 1000), (1000, 1000)]) {
      final a = await saveMarker(startMs);
      final b = await saveMarker(endMs);
      final id = await saveLoop(startMarkerId: a, endMarkerId: b);
      await repository.deleteMarker(a);
      await repository.deleteMarker(b);
      expect(await onlyLoop(), (endMs, startMs, null, null));
      await repository.deleteLoop(id);
    }
  });

  test('undo restores the marker under a new id and rebinds', () async {
    final a = await saveMarker(1000);
    final b = await saveMarker(5000);
    final id = await saveLoop(startMarkerId: a, endMarkerId: b);
    final loopBefore = (await loops()).single;
    await repository.deleteMarker(a);
    final restored = await saveMarker(1000);
    expect(restored, isNot(a));
    await repository.saveLoop(
      loopBefore.copyWith(startMarkerId: () => restored),
    );
    await saveMarker(2000, id: restored);
    expect(await onlyLoop(), (2000, 5000, restored, b));
    expect((await loops()).single.id, id);
  });

  test('deleting the song removes bound loops and markers', () async {
    final a = await saveMarker(1000);
    await saveLoop(endMs: 5000, startMarkerId: a);
    await repository.deleteItems(LibraryItems(songIds: {songId}));
    expect(await loops(), isEmpty);
    expect(await repository.watchMarkers(songId).first, isEmpty);
  });
}
