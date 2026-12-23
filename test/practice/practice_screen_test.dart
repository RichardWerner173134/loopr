import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/providers.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/practice_screen.dart';
import 'package:loopr/practice/practice_status_strip.dart';
import 'package:loopr/timeline/practice_timeline.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  late FakePlayer player;
  late FakeRepository repository;
  late AppLocalizations l10n;

  setUp(() {
    player = FakePlayer(hasView: true);
    repository = FakeRepository();
    l10n = lookupAppLocalizations(const Locale('de'));
  });

  Future<void> open(
    WidgetTester tester, {
    Song? song,
    Size size = const Size(400, 800),
    double textScale = 1,
    bool ready = true,
    double navigationBar = 0,
  }) async {
    tester.view
      ..padding = FakeViewPadding(bottom: navigationBar)
      ..viewPadding = FakeViewPadding(bottom: navigationBar)
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songRepositoryProvider.overrideWithValue(repository),
          playerFactoryProvider.overrideWithValue((_) => player),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PracticeScreen(song: song ?? youTubeSong()),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    if (ready) {
      player.becomeReady();
      await tester.pumpAndSettle();
    }
  }

  PracticeTimeline timeline(WidgetTester tester) =>
      tester.widget(find.byType(PracticeTimeline, skipOffstage: false));

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  void expectVideoUncovered(WidgetTester tester) {
    final view = tester.getRect(find.byKey(FakePlayer.viewKey));
    expect(view.width, greaterThanOrEqualTo(200));
    expect(view.height, greaterThanOrEqualTo(200));
    expect(find.byKey(FakePlayer.viewKey).hitTestable(), findsOneWidget);
    for (final sheet in find.byType(BottomSheet).evaluate()) {
      final box = sheet.renderObject! as RenderBox;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      expect(rect.overlaps(view), isFalse);
    }
  }

  testWidgets('controls are disabled while loading', (tester) async {
    await open(tester, ready: false);
    expect(find.text(l10n.practiceLoading), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.practicePlay));
    expect(player.plays, 0);
    expect(find.byKey(FakePlayer.viewKey), findsOneWidget);
  });

  group('sheets stay above a 48 dp navigation bar', () {
    for (final size in const [Size(320, 568), Size(400, 860)]) {
      final barTop = size.height - 48;

      void expectAboveBar(WidgetTester tester) {
        final targets = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is ButtonStyleButton ||
                widget is IconButton ||
                widget is ListTile ||
                widget is TextField,
          ),
        );
        expect(targets, findsWidgets);
        for (final target in targets.evaluate()) {
          final box = target.renderObject! as RenderBox;
          final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
          expect(bottom, lessThanOrEqualTo(barTop));
        }
      }

      testWidgets('speed at $size', (tester) async {
        await open(tester, size: size, navigationBar: 48);
        await tester.tap(find.byIcon(Icons.speed));
        await tester.pumpAndSettle();
        expectAboveBar(tester);
      });

      testWidgets('loop at $size', (tester) async {
        repository.addLoop(3000, 8000);
        await open(tester, size: size, navigationBar: 48);
        await tapText(tester, '0:03 – 0:08');
        await tester.tap(find.byTooltip(l10n.practiceLoopEdit));
        await tester.pumpAndSettle();
        expectAboveBar(tester);
      });

      testWidgets('marker actions and name at $size', (tester) async {
        await open(tester, size: size, navigationBar: 48);
        await tapText(tester, l10n.practiceMarker);
        timeline(tester).onMarkerLongPress(timeline(tester).markers.single);
        await tester.pumpAndSettle();
        expectAboveBar(tester);
        await tapText(tester, l10n.commonRename);
        expectAboveBar(tester);
      });
    }
  });

  testWidgets('timeline knows play, buffering and pause', (tester) async {
    await open(tester);
    expect(timeline(tester).isPlaying, isFalse);
    await tester.tap(find.byTooltip(l10n.practicePlay));
    await tester.pump();
    expect(timeline(tester).isPlaying, isTrue);
    player.emit(PlayerStatus.buffering);
    await tester.pump();
    expect(timeline(tester).isPlaying, isTrue);
    await tester.tap(find.byTooltip(l10n.practicePause));
    await tester.pump();
    expect(timeline(tester).isPlaying, isFalse);
  });

  testWidgets('play toggles to pause', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(l10n.practicePlay));
    await tester.pump();
    expect(player.plays, 1);
    await tester.tap(find.byTooltip(l10n.practicePause));
    await tester.pump();
    expect(player.pauses, 1);
  });

  testWidgets('A and B create an active loop, a third tap ends it', (
    tester,
  ) async {
    await open(tester);
    player.at(3000);
    await tapText(tester, l10n.practiceLoopSetStart);
    expect(find.text(l10n.practiceLoopStartSet('0:03')), findsOneWidget);
    player.at(8000);
    await tapText(tester, l10n.practiceLoopSetEnd);
    expect(timeline(tester).activeLoop?.end, ms(8000));
    expect(find.text('0:03 – 0:08'), findsOneWidget);
    await tapText(tester, l10n.practiceLoopOff);
    expect(timeline(tester).activeLoop, isNull);
    await tapText(tester, '0:03 – 0:08');
    expect(timeline(tester).activeLoop, isNotNull);
  });

  testWidgets('loop is nudged, renamed, deleted and restored', (tester) async {
    final id = repository.addLoop(3000, 8000);
    await open(tester);
    await tapText(tester, '0:03 – 0:08');
    await tester.tap(find.byTooltip(l10n.practiceLoopEdit));
    await tester.pumpAndSettle();
    expectVideoUncovered(tester);
    await tester.tap(find.byTooltip(l10n.practiceLoopStartLater(50)));
    await tester.pump();
    expect(find.text(l10n.practiceLoopStart('0:03,05')), findsOneWidget);
    expect(repository.loops.rows[id]?.start, ms(3050));
    await tapText(tester, l10n.commonRename);
    await tester.enterText(find.byType(TextField), 'Solo');
    await tester.tap(find.byTooltip(l10n.commonSave));
    await tester.pumpAndSettle();
    expect(find.text('Solo'), findsOneWidget);
    await tester.longPress(find.text('Solo'));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.commonDelete);
    expect(repository.loops.rows, isEmpty);
    await tapText(tester, l10n.practiceUndo);
    expect(repository.loops.rows.values.single.name, 'Solo');
    expect(timeline(tester).activeLoop, isNotNull);
  });

  testWidgets('marker needs one tap and can be named afterwards', (
    tester,
  ) async {
    await open(tester);
    player.at(42000);
    await tapText(tester, l10n.practiceMarker);
    expect(repository.markers.rows.values.single.position, ms(42000));
    expect(find.text(l10n.practiceMarkerAdded('0:42')), findsOneWidget);
    await tapText(tester, l10n.practiceMarkerName);
    await tester.enterText(find.byType(TextField), 'Refrain');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repository.markers.rows.values.single.name, 'Refrain');
  });

  testWidgets('long press deletes a marker with undo', (tester) async {
    await repository.saveMarker(Marker(songId: 1, position: ms(1000)));
    await open(tester);
    timeline(tester).onMarkerLongPress(timeline(tester).markers.single);
    await tester.pumpAndSettle();
    expectVideoUncovered(tester);
    await tapText(tester, l10n.commonDelete);
    expect(timeline(tester).markers, isEmpty);
    await tapText(tester, l10n.practiceUndo);
    expect(timeline(tester).markers.single.position, ms(1000));
  });

  testWidgets('long press deletes a chord with undo', (tester) async {
    await repository.saveChord(
      ChordEvent(
        songId: 1,
        position: ms(1000),
        chord: const ChordSymbol('A', ChordQuality.minor),
      ),
    );
    await open(tester);
    timeline(tester).onChordLongPress(timeline(tester).chords.single);
    await tester.pumpAndSettle();
    await tapText(tester, l10n.commonDelete);
    expect(find.text(l10n.practiceChordDeleted('Am')), findsOneWidget);
    await tapText(tester, l10n.practiceUndo);
    expect(timeline(tester).chords.single.chord.label, 'Am');
  });

  testWidgets('chord is stored where the button was tapped', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(l10n.practicePlay));
    player.at(5000);
    await tapText(tester, l10n.practiceChord);
    expectVideoUncovered(tester);
    player.at(9000);
    await tapText(tester, 'G');
    await tapText(tester, l10n.timelineChordApply);
    expect(repository.chords.rows.values.single.position, ms(5000));
    expect(repository.chords.rows.values.single.chord.label, 'G');
    timeline(tester).onChordLongPress(timeline(tester).chords.single);
    await tester.pumpAndSettle();
    await tapText(tester, l10n.practiceChordEdit);
    await tapText(tester, 'A');
    await tapText(tester, l10n.timelineChordApply);
    expect(repository.chords.rows.values.single.chord.label, 'A');
  });

  testWidgets('leaving with an open sheet and a running loop is clean', (
    tester,
  ) async {
    final id = repository.addLoop(3000, 8000);
    await open(tester);
    await tapText(tester, '0:03 – 0:08');
    player.delaySeeks = true;
    await tester.tap(find.byTooltip(l10n.practicePlay));
    player.at(8000);
    await tapText(tester, l10n.practiceMarker);
    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(player.disposed, isTrue);
    await player.completeSeek(landingAt: 3000);
    await tester.pump(const Duration(seconds: 10));
    expect(repository.loops.rows.keys, [id]);
  });

  testWidgets('notices disappear', (tester) async {
    await open(tester);
    await tapText(tester, l10n.practiceMarker);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text(l10n.practiceMarkerName), findsNothing);
  });

  testWidgets('speed is chosen in a sheet', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();
    expectVideoUncovered(tester);
    await tapText(tester, '0,75×');
    expect(player.state.value.speed, 0.75);
    expect(find.text('0,75×'), findsOneWidget);
  });

  testWidgets('back closes the sheet before the screen', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(find.text('0,75×'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsNothing);
    expect(player.disposed, isTrue);
  });

  testWidgets('pauses in the background', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(l10n.practicePlay));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(player.pauses, 1);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  });

  testWidgets('a failed save is shown', (tester) async {
    await open(tester);
    repository.failWrites = true;
    await tapText(tester, l10n.practiceMarker);
    expect(find.text(l10n.practiceSaveFailed), findsOneWidget);
  });

  group('errors', () {
    final messages = {
      PlayerErrorKind.notFound: (l10n) => l10n.practiceErrorVideoNotFound,
      PlayerErrorKind.accessLost: (l10n) => l10n.practiceErrorAccessLost,
      PlayerErrorKind.embeddingBlocked: (l10n) =>
          l10n.practiceErrorEmbeddingBlocked,
      PlayerErrorKind.offline: (l10n) => l10n.practiceErrorOffline,
      PlayerErrorKind.unknown: (l10n) => l10n.practiceErrorUnknown,
    };
    for (final kind in PlayerErrorKind.values) {
      testWidgets('$kind has a message and an action', (tester) async {
        await open(tester, size: const Size(320, 480), textScale: 2);
        player.emit(PlayerStatus.error, error: kind);
        await tester.pumpAndSettle();
        expect(find.text(messages[kind]!(l10n) as String), findsOneWidget);
        final canRetry =
            kind == PlayerErrorKind.offline || kind == PlayerErrorKind.unknown;
        expect(
          find.text(l10n.practiceRetry),
          canRetry ? findsOneWidget : findsNothing,
        );
        await tester.ensureVisible(find.text(l10n.practiceBack));
        await tapText(tester, l10n.practiceBack);
        expect(find.byType(PracticeScreen), findsNothing);
      });
    }

    testWidgets('retry opens a new player', (tester) async {
      await open(tester);
      final failed = player;
      player.emit(PlayerStatus.error, error: PlayerErrorKind.offline);
      await tester.pumpAndSettle();
      player = FakePlayer(hasView: true);
      await tester.tap(find.text(l10n.practiceRetry));
      await tester.pump();
      player.becomeReady();
      await tester.pumpAndSettle();
      expect(failed.disposed, isTrue);
      expect(find.byTooltip(l10n.practicePlay), findsOneWidget);
    });
  });

  group('layout', () {
    const sizes = [
      Size(320, 480),
      Size(320, 568),
      Size(360, 800),
      Size(568, 320),
      Size(800, 360),
      Size(800, 1280),
    ];
    for (final size in sizes) {
      for (final textScale in [1.0, 2.0, 3.0]) {
        for (final song in [youTubeSong(), localSong()]) {
          final kind = song.source is YouTubeSource ? 'video' : 'audio';
          testWidgets('$kind $size x$textScale fits', (tester) async {
            player = FakePlayer(hasView: kind == 'video');
            repository.addLoop(3000, 8000);
            await open(tester, song: song, size: size, textScale: textScale);
            final play = find.byTooltip(l10n.practicePlay);
            expect(tester.getSize(play).shortestSide, greaterThanOrEqualTo(56));
            expect(play.hitTestable(), findsOneWidget);
            if (kind == 'video') expectVideoUncovered(tester);
            final chipIcon = find.descendant(
              of: find.byType(ChoiceChip),
              matching: find.byIcon(Icons.repeat),
            );
            await tester.ensureVisible(chipIcon);
            await tester.tap(chipIcon);
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip(l10n.practiceLoopEdit));
            await tester.pumpAndSettle();
            if (kind == 'video') expectVideoUncovered(tester);
          });
        }
      }
    }

    testWidgets('timeline is fully visible in phone landscape', (tester) async {
      await open(tester, size: const Size(740, 336));
      final strip = tester.getRect(find.byType(PracticeStatusStrip));
      final area = tester.getRect(find.byType(PracticeTimeline));
      final play = tester.getRect(find.byTooltip(l10n.practicePlay));
      expect(area.top, greaterThanOrEqualTo(strip.bottom));
      expect(area.bottom, lessThanOrEqualTo(play.top));
    });

    testWidgets('rotation keeps the player and an open sheet', (tester) async {
      await open(tester);
      final element = tester.element(find.byKey(FakePlayer.viewKey));
      await tester.tap(find.byIcon(Icons.speed));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(800, 400);
      await tester.pumpAndSettle();
      expect(tester.element(find.byKey(FakePlayer.viewKey)), same(element));
      expect(find.text('0,75×'), findsOneWidget);
    });

    testWidgets('naming works above the keyboard', (tester) async {
      await open(tester, size: const Size(320, 640));
      await tapText(tester, l10n.practiceMarker);
      await tapText(tester, l10n.practiceMarkerName);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expectVideoUncovered(tester);
      final field = tester.getRect(find.byType(TextField));
      expect(field.bottom, lessThanOrEqualTo(360));
    });
  });
}
