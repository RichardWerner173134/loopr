import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/providers.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/bar_colors.dart';
import 'package:loopr/practice/control_bar.dart';
import 'package:loopr/practice/list_panel.dart';
import 'package:loopr/practice/loop_edges.dart';
import 'package:loopr/practice/practice_buttons.dart';
import 'package:loopr/practice/practice_format.dart';
import 'package:loopr/practice/practice_screen.dart';
import 'package:loopr/practice/split_pill.dart';
import 'package:loopr/timeline/chord_keys.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

final popup = find.byWidgetPredicate(
  (widget) => widget is BottomSheet || widget is ListPanel,
  skipOffstage: false,
);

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

  Finder timelineFinder() => find.byType(SheetTimeline);

  Future<void> openLoopEditor(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
    await tester.pumpAndSettle();
    for (final target in [
      find.byTooltip(l10n.practiceEditItem(label)),
      find.text(l10n.practiceEdit),
    ]) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey(LoopEdge.start)), findsOneWidget);
  }

  SheetTimeline timeline(WidgetTester tester) =>
      tester.widget(find.byType(SheetTimeline, skipOffstage: false));

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  void expectVideoUncovered(WidgetTester tester) {
    final view = tester.getRect(find.byKey(FakePlayer.viewKey));
    expect(view.width, greaterThanOrEqualTo(200));
    expect(view.height, greaterThanOrEqualTo(200));
    expect(find.byKey(FakePlayer.viewKey).hitTestable(), findsOneWidget);
    for (final sheet in popup.evaluate()) {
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

      Future<void> expectAboveBar(WidgetTester tester) async {
        final targets = find.descendant(
          of: popup,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is ButtonStyleButton ||
                widget is IconButton ||
                widget is ListTile ||
                widget is PanelEntry ||
                widget is TextField,
          ),
        );
        expect(targets, findsWidgets);
        for (var i = 0; i < targets.evaluate().length; i++) {
          await tester.ensureVisible(targets.at(i));
          await tester.pump();
          expect(
            tester.getRect(targets.at(i)).bottom,
            lessThanOrEqualTo(barTop),
          );
        }
      }

      testWidgets('speed at $size', (tester) async {
        await open(tester, size: size, navigationBar: 48);
        await tester.tap(find.byIcon(Icons.speed));
        await tester.pumpAndSettle();
        await expectAboveBar(tester);
      });

      testWidgets('loop at $size', (tester) async {
        repository.addLoop(3000, 8000);
        await open(tester, size: size, navigationBar: 48);
        for (final position in [1000, 9000]) {
          await repository.saveMarker(
            Marker(songId: 1, position: ms(position)),
          );
        }
        await tester.pumpAndSettle();
        await openLoopEditor(tester, '0:03–0:08');
        await expectAboveBar(tester);
        await tester.tap(find.byKey(const ValueKey(LoopEdge.start)));
        await tester.pumpAndSettle();
        await expectAboveBar(tester);
      });

      testWidgets('marker and loop lists at $size', (tester) async {
        for (var i = 1; i < 9; i++) {
          await repository.saveMarker(
            Marker(songId: 1, position: ms(i * 2000)),
          );
          repository.addLoop(i * 1000, i * 1000 + 5000);
        }
        await open(tester, size: size, navigationBar: 48);
        for (final menu in [l10n.practiceMarkerMenu, l10n.practiceLoopMenu]) {
          await tester.tap(find.byTooltip(menu));
          await tester.pumpAndSettle();
          await expectAboveBar(tester);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(l10n.practiceLoopNewFromMarkers));
        await tester.pumpAndSettle();
        await tapText(tester, l10n.practiceLoopNewFromMarkers);
        expect(find.text(l10n.practiceLoopFirstMarker), findsOneWidget);
        await expectAboveBar(tester);
      });

      testWidgets('marker actions and name at $size', (tester) async {
        await open(tester, size: size, navigationBar: 48);
        await tapText(tester, l10n.practiceMarker);
        timeline(tester).onMarkerLongPress(timeline(tester).markers.single);
        await tester.pumpAndSettle();
        await expectAboveBar(tester);
        await tapText(tester, l10n.commonRename);
        await expectAboveBar(tester);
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

  testWidgets('A and B create an active loop, then one tap toggles it', (
    tester,
  ) async {
    await open(tester);
    player.at(3000);
    await tapText(tester, l10n.practiceLoopSetA);
    expect(find.text(l10n.practiceLoopStartAt('0:03')), findsOneWidget);
    player.at(8000);
    await tapText(tester, l10n.practiceLoopSetB);
    expect(timeline(tester).activeLoop?.end, ms(8000));
    expect(find.text(l10n.practiceLoopOn), findsOneWidget);
    await tapText(tester, '0:03–0:08');
    expect(timeline(tester).activeLoop, isNull);
    expect(find.text(l10n.practiceLoopIsOff), findsOneWidget);
    await tapText(tester, '0:03–0:08');
    expect(timeline(tester).activeLoop, isNotNull);
  });

  testWidgets('A can be cancelled', (tester) async {
    await open(tester);
    await tapText(tester, l10n.practiceLoopSetA);
    await tester.tap(find.byTooltip(l10n.practiceLoopCancel));
    await tester.pumpAndSettle();
    expect(find.text(l10n.practiceLoopSetA), findsOneWidget);
  });

  testWidgets('another loop is picked and a new one started in the menu', (
    tester,
  ) async {
    repository.addLoop(3000, 8000);
    repository.addLoop(20000, 30000);
    await open(tester);
    expect(find.text('0:20–0:30'), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
    await tester.pumpAndSettle();
    await tapText(tester, '0:03–0:08');
    expect(timeline(tester).activeLoop?.start, ms(3000));
    await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.practiceLoopNewHere);
    expect(find.text(l10n.practiceLoopSetB), findsOneWidget);
  });

  testWidgets('loop is nudged, renamed, deleted and restored', (tester) async {
    final id = repository.addLoop(3000, 8000);
    await open(tester);
    await tapText(tester, '0:03–0:08');
    await openLoopEditor(tester, '0:03–0:08');
    expectVideoUncovered(tester);
    await tester.tap(find.byTooltip(l10n.practiceLoopStartLater(50)));
    await tester.pump();
    expect(find.text(l10n.practiceLoopStart('0:03,05')), findsOneWidget);
    expect(repository.loops.rows[id]?.start, ms(3050));
    await tapText(tester, l10n.commonRename);
    await tester.enterText(find.byType(TextField), 'Solo');
    await tester.tap(find.byTooltip(l10n.commonSave));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.commonDelete);
    expect(repository.loops.rows, isEmpty);
    await tapText(tester, l10n.practiceUndo);
    expect(repository.loops.rows.values.single.name, 'Solo');
    expect(timeline(tester).activeLoop, isNotNull);
  });

  testWidgets('a loop is made from two markers and an edge detached', (
    tester,
  ) async {
    await repository.saveMarker(
      Marker(songId: 1, position: ms(5000), name: 'Strophe'),
    );
    await repository.saveMarker(
      Marker(songId: 1, position: ms(9000), name: 'Refrain'),
    );
    await open(tester);
    await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.practiceLoopNewFromMarkers);
    await tester.tap(find.widgetWithText(ListTile, 'Strophe'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.practiceLoopSecondMarker), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Refrain'));
    await tester.pumpAndSettle();
    final loop = timeline(tester).activeLoop!;
    expect((loop.start, loop.end), (ms(5000), ms(9000)));
    timeline(tester).onMarkerMoved(
      timeline(tester).markers.last.copyWith(position: ms(12000)),
    );
    await tester.pumpAndSettle();
    expect(timeline(tester).activeLoop?.end, ms(12000));
    await openLoopEditor(tester, '0:05–0:12');
    await tester.tap(find.byKey(const ValueKey(LoopEdge.end)));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.practiceLoopEdgeFree);
    expect(timeline(tester).activeLoop?.endMarkerId, isNull);
    expect(timeline(tester).activeLoop?.startMarkerId, isNotNull);
  });

  testWidgets('loop edges name unnamed markers by number and time', (
    tester,
  ) async {
    await repository.saveMarker(Marker(songId: 1, position: ms(5000)));
    await repository.saveMarker(Marker(songId: 1, position: ms(9000)));
    await repository.saveLoop(
      LoopRegion(songId: 1, start: ms(5000), end: ms(20000), startMarkerId: 1),
    );
    await open(tester);
    await openLoopEditor(tester, '0:05–0:20');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(LoopEdge.start)),
        matching: find.text('1 · 0:05'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey(LoopEdge.end)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '2 · 0:09'));
    await tester.pumpAndSettle();
    expect(timeline(tester).activeLoop, isNull);
    expect(repository.resolvedLoops.single.endMarkerId, 2);
  });

  testWidgets('markers that meet show why the loop went off', (tester) async {
    await repository.saveMarker(Marker(songId: 1, position: ms(5000)));
    await repository.saveMarker(Marker(songId: 1, position: ms(9000)));
    await repository.saveLoop(
      LoopRegion(
        songId: 1,
        start: ms(5000),
        end: ms(9000),
        startMarkerId: 1,
        endMarkerId: 2,
      ),
    );
    await open(tester);
    await tapText(tester, '0:05–0:09');
    timeline(
      tester,
    ).onMarkerMoved(timeline(tester).markers.last.copyWith(position: ms(5000)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.practiceLoopTooShortNotice), findsOneWidget);
    expect(find.text(l10n.practiceLoopTooShort), findsOneWidget);
  });

  testWidgets('back to marker jumps, and its menu picks another', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(l10n.practiceSongStart), findsOneWidget);
    player.at(5000);
    await tapText(tester, l10n.practiceMarker);
    player.at(9000);
    await tapText(tester, l10n.practiceMarker);
    await tester.tap(find.text(l10n.practiceReturnTo));
    await tester.pumpAndSettle();
    expect(player.seeks, [ms(9000)]);
    await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
    await tester.pumpAndSettle();
    expectVideoUncovered(tester);
    await tester.tap(find.widgetWithText(PanelEntry, '0:05'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.practiceReturnTo));
    await tester.pumpAndSettle();
    expect(player.seeks, [ms(9000), ms(5000)]);
  });

  testWidgets('markers are renamed and deleted in the menu', (tester) async {
    await repository.saveMarker(Marker(songId: 1, position: ms(5000)));
    await open(tester);
    await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.practiceEditItem('1')));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.commonRename);
    await tester.enterText(find.byType(TextField), 'Intro');
    await tester.tap(find.byTooltip(l10n.commonSave));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.practiceEditItem('Intro')));
    await tester.pumpAndSettle();
    await tapText(tester, l10n.commonDelete);
    expect(find.text(l10n.practiceMarkersEmpty), findsOneWidget);
    await tapText(tester, l10n.practiceUndo);
    expect(repository.markers.rows.values.single.name, 'Intro');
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
    await tester.tap(
      find.descendant(of: find.byType(ChordKeys), matching: find.text('A')),
    );
    await tester.pumpAndSettle();
    expect(repository.chords.rows.values.single.chord.label, 'A');
  });

  testWidgets('leaving with an open sheet and a running loop is clean', (
    tester,
  ) async {
    final id = repository.addLoop(3000, 8000);
    await open(tester);
    await tapText(tester, '0:03–0:08');
    player.delaySeeks = true;
    await tester.tap(find.byTooltip(l10n.practicePlay));
    player.at(8000);
    await tapText(tester, l10n.practiceMarker);
    await tapText(tester, l10n.practiceChord);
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
    await tester.pumpAndSettle();
    expect(find.text(l10n.practiceMarkerName), findsNothing);
  });

  testWidgets('a toast floats between the video and the control bar', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, l10n.practiceMarker);
    final toast = tester.getRect(
      find
          .ancestor(
            of: find.text(l10n.practiceMarkerName),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(find.text(youTubeSong().title), findsOneWidget);
    expect(
      tester.getRect(find.byKey(FakePlayer.viewKey)).overlaps(toast),
      isFalse,
    );
    expect(tester.getRect(find.byType(ControlBar)).overlaps(toast), isFalse);
  });

  group('speed slider', () {
    const youTubeSpeeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    final localSpeeds = [for (var i = 25; i <= 150; i++) i / 100];

    Future<void> openSpeed(
      WidgetTester tester,
      List<double> speeds, {
      Size size = const Size(400, 800),
      double textScale = 1,
    }) async {
      player.speeds = speeds;
      await open(tester, size: size, textScale: textScale, navigationBar: 48);
      await tester.tap(find.byIcon(Icons.speed));
      await tester.pumpAndSettle();
    }

    double current() => player.state.value.speed;

    Rect track(WidgetTester tester) =>
        tester.getRect(find.byType(Slider)).deflate(20).deflate(2);

    Offset positionOf(WidgetTester tester, List<double> speeds, double speed) {
      final area = track(tester);
      final fraction = (speed - speeds.first) / (speeds.last - speeds.first);
      return Offset(area.left + area.width * fraction, area.center.dy);
    }

    for (final (name, speeds, steps) in [
      ('YouTube', youTubeSpeeds, [0.75, 1.0, 1.25]),
      ('local', localSpeeds, [0.99, 1.0, 1.01]),
    ]) {
      testWidgets('$name speeds sit in proportion to their value', (
        tester,
      ) async {
        await openSpeed(tester, speeds);
        for (final speed in [speeds.first, 0.5, 1.0, speeds.last]) {
          await tester.tapAt(positionOf(tester, speeds, speed));
          await tester.pumpAndSettle();
          expect(current(), closeTo(speed, 0.011));
          expect(speeds, contains(current()));
        }
      });

      testWidgets('$name speed follows the finger', (tester) async {
        await openSpeed(tester, speeds);
        final gesture = await tester.startGesture(
          positionOf(tester, speeds, 1),
        );
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(-6, 0));
          await tester.pump();
          expect(speeds, contains(current()));
        }
        expect(current(), lessThan(0.8));
        await gesture.up();
        expect(popup, findsOneWidget);
      });

      testWidgets('$name buttons move by one offered value', (tester) async {
        await openSpeed(tester, speeds);
        await tester.tap(find.byTooltip(l10n.practiceSpeedSlower));
        await tester.pumpAndSettle();
        expect(current(), steps[0]);
        await tester.tap(find.byTooltip(l10n.practiceSpeedFaster));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(l10n.practiceSpeedFaster));
        await tester.pumpAndSettle();
        expect(current(), steps[2]);
        await tester.tap(find.byTooltip(l10n.practiceSpeedReset));
        await tester.pumpAndSettle();
        expect(current(), 1);
      });

      testWidgets('$name slider speaks and steps', (tester) async {
        final semantics = tester.ensureSemantics();
        await openSpeed(tester, speeds);
        final slider = find.semantics.byPredicate(
          (node) =>
              node.flagsCollection.isSlider && node.label == l10n.practiceSpeed,
        );
        final node = slider.evaluate().single;
        expect(node.value, '1×');
        tester.semantics.increase(slider);
        await tester.pumpAndSettle();
        expect(current(), steps[2]);
        tester.semantics.decrease(slider);
        await tester.pumpAndSettle();
        expect(current(), 1);
        semantics.dispose();
      });

      for (final size in const [Size(320, 568), Size(568, 320)]) {
        for (final textScale in [1.0, 3.0]) {
          testWidgets('$name fits $size x$textScale', (tester) async {
            await openSpeed(tester, speeds, size: size, textScale: textScale);
            for (final target in [
              find.byType(Slider),
              find.byTooltip(l10n.practiceSpeedSlower),
              find.byTooltip(l10n.practiceSpeedFaster),
            ]) {
              await tester.ensureVisible(target);
              await tester.pump();
              final area = tester.getRect(target);
              expect(area.height, greaterThanOrEqualTo(48));
              expect(area.bottom, lessThanOrEqualTo(size.height - 48));
              expect(target.hitTestable(), findsOneWidget);
            }
          });
        }
      }
    }

    testWidgets('ends disable their button', (tester) async {
      await openSpeed(tester, youTubeSpeeds);
      await tester.tapAt(positionOf(tester, youTubeSpeeds, 2));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.practiceSpeedFaster));
      expect(current(), 2);
    });

    testWidgets('values have at most two decimals', (tester) async {
      for (final (speed, label) in [
        (1.0, '1×'),
        (0.5, '0,5×'),
        (0.85, '0,85×'),
        (0.8500000000000001, '0,85×'),
        (1.25, '1,25×'),
      ]) {
        expect(formatSpeed(l10n, speed), label);
      }
      await openSpeed(tester, localSpeeds);
      await tester.tap(find.byTooltip(l10n.practiceSpeedSlower));
      await tester.pumpAndSettle();
      expect(find.text('0,99×'), findsNWidgets(2));
    });
  });

  testWidgets('back closes the sheet before the screen', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.speed));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(popup, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsNothing);
    expect(player.disposed, isTrue);
  });

  group('at most one popup', () {
    int popups() => popup.evaluate().length;

    Future<void> tapAtOnce(WidgetTester tester, List<Finder> targets) async {
      for (final target in targets) {
        await tester.tap(target, warnIfMissed: false);
      }
      await tester.pumpAndSettle();
    }

    final speed = find.byIcon(Icons.speed);
    Finder loopMenu() => find.byTooltip(l10n.practiceLoopMenu);
    Finder markerMenu() => find.byTooltip(l10n.practiceMarkerMenu);

    Future<void> openWithMarker(WidgetTester tester) async {
      await repository.saveMarker(Marker(songId: 1, position: ms(5000)));
      repository.addLoop(3000, 8000);
      await open(tester);
    }

    testWidgets('tapping one button repeatedly', (tester) async {
      await openWithMarker(tester);
      for (final button in [
        speed,
        loopMenu(),
        markerMenu(),
        find.text(l10n.practiceChord),
      ]) {
        await tapAtOnce(tester, [button, button, button]);
        expect(popups(), 1);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(popups(), 0);
        expect(find.byType(PracticeScreen), findsOneWidget);
      }
    });

    testWidgets('tapping several buttons at once', (tester) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [
        speed,
        loopMenu(),
        find.text(l10n.practiceChord),
        markerMenu(),
      ]);
      expect(popups(), 1);
      expect(find.widgetWithText(PanelEntry, '1'), findsOneWidget);
    });

    testWidgets('the button of the open popup closes it', (tester) async {
      await openWithMarker(tester);
      for (final button in [speed, loopMenu(), markerMenu()]) {
        await tapAtOnce(tester, [button]);
        expect(popups(), 1);
        await tapAtOnce(tester, [button]);
        expect(popups(), 0);
      }
    });

    testWidgets('another button replaces the open popup', (tester) async {
      await openWithMarker(tester);
      for (final button in [speed, loopMenu(), markerMenu(), speed]) {
        await tapAtOnce(tester, [button]);
        expect(popups(), 1);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(popups(), 0);
      expect(find.byType(PracticeScreen), findsOneWidget);
    });

    testWidgets('long press replaces the open popup', (tester) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [speed]);
      timeline(tester).onMarkerLongPress(timeline(tester).markers.single);
      timeline(tester).onMarkerLongPress(timeline(tester).markers.single);
      await tester.pumpAndSettle();
      expect(popups(), 1);
      expect(find.text(l10n.commonRename), findsOneWidget);
    });

    testWidgets('steps of a flow replace each other', (tester) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [markerMenu()]);
      final edit = find.byTooltip(l10n.practiceEditItem('1'));
      await tapAtOnce(tester, [edit, edit]);
      expect(popups(), 1);
      final rename = find.text(l10n.commonRename);
      await tapAtOnce(tester, [rename, rename]);
      expect(popups(), 1);
      expect(find.byType(TextField), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(popups(), 0);

      await openLoopEditor(tester, '0:03–0:08');
      expect(popups(), 1);
      await tapAtOnce(tester, [find.byKey(const ValueKey(LoopEdge.start))]);
      expect(popups(), 1);
      await tapAtOnce(tester, [find.widgetWithText(ListTile, '1 · 0:05')]);
      expect(popups(), 1);
      expect(find.byKey(const ValueKey(LoopEdge.start)), findsOneWidget);
      await tapAtOnce(tester, [find.text(l10n.commonRename)]);
      expect(popups(), 1);
      await tapAtOnce(tester, [speed]);
      expect(popups(), 1);
      await tapAtOnce(tester, [loopMenu()]);
      expect(popups(), 1);
      await tapAtOnce(tester, [find.text(l10n.practiceLoopNewHere)]);
      expect(popups(), 0);
    });

    testWidgets('choosing an entry twice only closes the popup', (
      tester,
    ) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [markerMenu()]);
      final entry = find.widgetWithText(PanelEntry, '1');
      await tapAtOnce(tester, [entry, entry]);
      expect(popups(), 0);
      expect(timelineFinder(), findsOneWidget);
    });

    testWidgets('typed input is not replaced', (tester) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [markerMenu()]);
      await tapAtOnce(tester, [find.byTooltip(l10n.practiceEditItem('1'))]);
      await tapAtOnce(tester, [find.text(l10n.commonRename)]);
      await tester.enterText(find.byType(TextField), 'Solo');
      await tapAtOnce(tester, [speed]);
      expect(popups(), 1);
      expect(find.text('Solo'), findsOneWidget);
      expect(find.text(l10n.practiceInputOpen), findsOneWidget);
      await tapAtOnce(tester, [find.byTooltip(l10n.commonSave)]);
      expect(repository.markers.rows.values.single.name, 'Solo');
    });

    testWidgets('the back arrow closes the popup first', (tester) async {
      await openWithMarker(tester);
      await tapAtOnce(tester, [speed]);
      await tapAtOnce(tester, [find.byTooltip(l10n.practiceBack)]);
      expect(popups(), 0);
      expect(find.byType(PracticeScreen), findsOneWidget);
      await tapAtOnce(tester, [find.byTooltip(l10n.practiceBack)]);
      expect(find.byType(PracticeScreen), findsNothing);
    });
  });

  group('control bar', () {
    final markerPill = find.byType(MarkerPill);
    final loopPill = find.byType(LoopPill);
    final transport = find.byType(TransportGroup);

    Future<void> openWithPlaces(
      WidgetTester tester, {
      Size size = const Size(412, 891),
      bool video = false,
      double textScale = 1,
      double navigationBar = 48,
      String? name,
    }) async {
      player = FakePlayer(hasView: video);
      await repository.saveMarker(
        Marker(songId: 1, position: ms(5000), name: name),
      );
      repository.addLoop(3000, 8000);
      await open(
        tester,
        song: video ? youTubeSong() : localSong(),
        size: size,
        textScale: textScale,
        navigationBar: navigationBar,
      );
    }

    Color? pillColor(WidgetTester tester) => tester
        .widget<Material>(
          find.descendant(of: loopPill, matching: find.byType(Material)).first,
        )
        .color;

    for (final size in const [
      Size(320, 568),
      Size(360, 776),
      Size(412, 891),
      Size(568, 320),
      Size(740, 336),
      Size(843, 388),
    ]) {
      for (final video in [false, true]) {
        for (final textScale in [1.0, 2.0, 3.0]) {
          testWidgets('is complete at $size, video $video x$textScale', (
            tester,
          ) async {
            await openWithPlaces(
              tester,
              size: size,
              video: video,
              textScale: textScale,
            );
            final marker = tester.getRect(find.byType(AddMarkerButton));
            final back = tester.getRect(find.byType(SkipButton).first);
            final play = tester.getRect(find.byTooltip(l10n.practicePlay));
            final forward = tester.getRect(find.byType(SkipButton).last);
            final chord = tester.getRect(find.byType(AddChordButton));
            final row = [marker, back, play, forward, chord];
            for (var i = 1; i < row.length; i++) {
              expect(row[i].left, greaterThanOrEqualTo(row[i - 1].right - 0.1));
              expect(row[i].center.dy, closeTo(row[0].center.dy, 0.1));
            }
            expect(back.right, closeTo(play.left, 0.1));
            expect(forward.left, closeTo(play.right, 0.1));
            for (final target in [back, forward]) {
              expect(target.shortestSide, greaterThanOrEqualTo(56));
            }
            final pills = [
              tester.getRect(markerPill),
              tester.getRect(loopPill),
            ];
            expect(pills[0].width, closeTo(pills[1].width, 0.1));
            expect(pills[0].height, closeTo(pills[1].height, 0.1));
            final all = [...row, ...pills];
            for (final (index, target) in all.indexed) {
              expect(target.shortestSide, greaterThanOrEqualTo(48));
              expect(target.left, greaterThanOrEqualTo(8));
              expect(target.right, lessThanOrEqualTo(size.width - 8));
              expect(target.bottom, lessThanOrEqualTo(size.height - 48));
              for (final other in all.skip(index + 1)) {
                expect(target.deflate(0.1).overlaps(other), isFalse);
              }
            }
            for (final pill in pills) {
              expect(pill.height, greaterThanOrEqualTo(56));
            }
            if (video) expectVideoUncovered(tester);
          });
        }
      }
    }

    testWidgets('sits at the same place with and without video', (
      tester,
    ) async {
      final spots = <Rect>{};
      for (final video in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        await openWithPlaces(tester, video: video);
        spots.add(tester.getRect(find.byType(ControlBar)));
        expect(
          tester.getRect(find.byType(ControlBar)).top,
          greaterThanOrEqualTo(tester.getRect(timelineFinder()).bottom),
        );
        expect(
          tester.getSize(timelineFinder()).height,
          greaterThanOrEqualTo(280),
        );
      }
      expect(spots, hasLength(1));
      expect(spots.single.bottom, closeTo(891 - 48, 0.1));
      expect(tester.getCenter(transport).dx, 206);
    });

    testWidgets('an active loop is bright and keeps its shape', (tester) async {
      await openWithPlaces(tester);
      final colors = BarColors.of(tester.element(loopPill));
      final shape = tester.getRect(loopPill);
      expect(pillColor(tester), colors.pill);
      await tapText(tester, '0:03–0:08');
      expect(pillColor(tester), colors.active);
      expect(tester.getRect(loopPill), shape);
    });

    testWidgets('lists open above their button and leave the bar usable', (
      tester,
    ) async {
      await openWithPlaces(tester);
      for (final (pill, menu) in [
        (markerPill, l10n.practiceMarkerMenu),
        (loopPill, l10n.practiceLoopMenu),
      ]) {
        final arrow = find.descendant(
          of: pill,
          matching: find.byIcon(Icons.expand_more),
        );
        expect(arrow, findsNothing);
        await tester.tap(find.byTooltip(menu));
        await tester.pumpAndSettle();
        expect(arrow, findsOneWidget);
        final panel = tester.getRect(
          find.descendant(of: popup, matching: find.byType(Material)).first,
        );
        final button = tester.getRect(pill);
        expect(panel.bottom, lessThanOrEqualTo(button.top));
        expect(panel.bottom, greaterThan(button.top - 16));
        expect(
          pill == markerPill
              ? panel.left - button.left
              : panel.right - button.right,
          closeTo(0, 0.1),
        );
        final plays = player.plays + player.pauses;
        await tester.tap(find.byType(PlayButton));
        await tester.pump();
        expect(player.plays + player.pauses, plays + 1);
        await tester.tap(find.byTooltip(menu));
        await tester.pumpAndSettle();
        expect(popup, findsNothing);
        expect(arrow, findsNothing);
      }
    });

    testWidgets('the arrow recovers when a list vanishes in an error', (
      tester,
    ) async {
      await openWithPlaces(tester);
      await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
      await tester.pumpAndSettle();
      player.emit(PlayerStatus.error, error: PlayerErrorKind.offline);
      await tester.pumpAndSettle();
      player = FakePlayer();
      await tester.tap(find.text(l10n.practiceRetry));
      await tester.pump();
      player.becomeReady();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.expand_more), findsNothing);
      await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
      await tester.pumpAndSettle();
      expect(popup, findsOneWidget);
    });

    testWidgets('without markers it returns to the start', (tester) async {
      await open(tester);
      player.at(9000);
      await tapText(tester, l10n.practiceSongStart);
      expect(player.seeks, [Duration.zero]);
      await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
      await tester.pumpAndSettle();
      expect(find.text(l10n.practiceMarkersEmpty), findsOneWidget);
    });

    testWidgets('shows the time of the marker beside its name', (tester) async {
      await openWithPlaces(tester, name: 'Refrain');
      for (final text in ['Refrain', '0:05']) {
        expect(
          find.descendant(of: markerPill, matching: find.text(text)),
          findsOneWidget,
        );
      }
    });

    testWidgets('long names stay inside the pill and the list', (tester) async {
      final name = 'Refrain nach dem zweiten Solo ' * 3;
      await openWithPlaces(tester, size: const Size(320, 568), name: name);
      final pill = tester.getRect(markerPill);
      final text = tester.getRect(
        find.descendant(of: markerPill, matching: find.text(name)),
      );
      expect(text.right, lessThan(pill.right - 54));
      await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip(l10n.practiceEditItem(name)).hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('a loop is deleted in the list and restored', (tester) async {
      await openWithPlaces(tester);
      await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.practiceEditItem('0:03–0:08')));
      await tester.pumpAndSettle();
      await tapText(tester, l10n.commonDelete);
      expect(repository.loops.rows, isEmpty);
      expect(find.text(l10n.practiceLoopNewHere), findsOneWidget);
      await tapText(tester, l10n.practiceUndo);
      expect(repository.loops.rows, hasLength(1));
    });

    testWidgets('tall sheets cover the bar and give it back', (tester) async {
      for (final size in const [Size(412, 891), Size(843, 388)]) {
        await tester.pumpWidget(const SizedBox());
        await openWithPlaces(tester, size: size, video: true);
        final bar = tester.getRect(find.byType(ControlBar));
        await tapText(tester, l10n.practiceChord);
        expectVideoUncovered(tester);
        expect(
          tester.getRect(find.text(l10n.timelineChordApply)).bottom,
          inInclusiveRange(bar.top, size.height - 48),
        );
        await tapText(tester, l10n.commonCancel);
        expect(tester.getRect(find.byType(ControlBar)), bar);
        await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
        await tester.pumpAndSettle();
        expect(popup, findsOneWidget);
      }
    });

    testWidgets('rotation keeps an open list', (tester) async {
      await openWithPlaces(tester, video: true);
      await tester.tap(find.byTooltip(l10n.practiceMarkerMenu));
      await tester.pumpAndSettle();
      for (final size in const [Size(843, 388), Size(412, 891)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(popup, findsOneWidget);
        expectVideoUncovered(tester);
      }
    });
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

    testWidgets('a lost file can be chosen again', (tester) async {
      await open(tester, song: localSong());
      player.emit(PlayerStatus.error, error: PlayerErrorKind.accessLost);
      await tester.pumpAndSettle();
      expect(find.text(l10n.practiceRetry), findsNothing);
      expect(find.text(l10n.practiceChooseFile), findsOneWidget);
    });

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
          final isVideo = song.source is YouTubeSource;
          final name =
              ''
              '${isVideo ? 'video' : 'audio'} $size x$textScale';
          testWidgets('$name fits', (tester) async {
            player = FakePlayer(hasView: isVideo);
            repository.addLoop(3000, 8000);
            await repository.saveMarker(
              Marker(songId: 1, position: ms(3000), name: 'Refrain'),
            );
            await open(
              tester,
              song: song,
              size: size,
              textScale: textScale,
              navigationBar: 48,
            );
            final play = find.byTooltip(l10n.practicePlay);
            expect(tester.getSize(play).shortestSide, greaterThanOrEqualTo(64));
            expect(play.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(play).bottom,
              lessThanOrEqualTo(size.height - 48),
            );
            if (isVideo) expectVideoUncovered(tester);
            await tester.ensureVisible(find.byType(SplitPill).last);
            await openLoopEditor(tester, '0:03–0:08');
            if (isVideo) expectVideoUncovered(tester);
          });
        }
      }
    }

    testWidgets('gives the timeline most of a phone', (tester) async {
      await open(tester, size: const Size(400, 860), navigationBar: 48);
      expect(
        tester.getSize(timelineFinder()).height,
        greaterThanOrEqualTo(300),
      );
      for (final button
          in find
              .byWidgetPredicate(
                (widget) => widget is ButtonStyleButton || widget is IconButton,
              )
              .evaluate()) {
        expect(button.size!.shortestSide, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('keeps controls and timeline in landscape', (tester) async {
      await open(tester, size: const Size(740, 336));
      final timeline = tester.getRect(timelineFinder());
      expect(timeline.height, greaterThanOrEqualTo(140));
      expect(timeline.bottom, lessThanOrEqualTo(336));
      expect(timelineFinder().hitTestable(), findsOneWidget);
    });

    for (final size in const [Size(320, 568), Size(568, 320), Size(400, 860)]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('header shows position and zoom at $size x$textScale', (
          tester,
        ) async {
          await open(tester, size: size, textScale: textScale);
          final zoomIn = find.byTooltip(l10n.timelineZoomIn);
          final position = tester.getRect(find.byType(TimelinePositionLabel));
          final title = tester.getRect(find.textContaining('langer Titel'));
          final zoom = tester.getRect(zoomIn);
          final speed = tester.getRect(find.byTooltip(l10n.practiceSpeed));
          expect(position.top, greaterThanOrEqualTo(title.bottom - 0.01));
          expect(position.height, greaterThanOrEqualTo(14));
          expect(title.width, greaterThan(60));
          expect(zoom.left, greaterThanOrEqualTo(title.right));
          expect(speed.left, greaterThanOrEqualTo(zoom.right));
          await tester.tap(zoomIn);
          await tester.pumpAndSettle();
          expect(find.byTooltip(l10n.timelineWholeSong), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final isVideo in [true, false]) {
      for (final size in const [Size(400, 860), Size(820, 370)]) {
        testWidgets('exposes all controls to screen readers, '
            'video $isVideo at $size', (tester) async {
          final semantics = tester.ensureSemantics();
          player = FakePlayer(hasView: isVideo);
          repository.addLoop(3000, 8000);
          await open(
            tester,
            song: isVideo ? youTubeSong() : localSong(),
            size: size,
          );
          final header = [
            find.semantics.byLabel(
              RegExp(isVideo ? 'langer Titel' : 'Testlied'),
            ),
            for (final tooltip in [l10n.practiceBack, l10n.practiceSpeed])
              find.semantics.byPredicate((node) => node.tooltip == tooltip),
          ];
          final controls = [
            for (final tooltip in [
              l10n.practicePlay,
              l10n.practiceSkipBack(5),
              l10n.practiceLoopMenu,
            ])
              find.semantics.byPredicate((node) => node.tooltip == tooltip),
            find.semantics.byLabel(l10n.practiceMarker),
          ];
          for (final target in [...header, ...controls]) {
            expect(target, findsOne);
          }
          if (isVideo) {
            expect(find.semantics.byLabel('video'), findsOne);
          }
          await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
          await tester.pumpAndSettle();
          for (final target in header) {
            expect(target, findsOne);
          }
          semantics.dispose();
        });
      }
    }

    testWidgets('rotation keeps player, position, loop and open sheet', (
      tester,
    ) async {
      repository.addLoop(3000, 8000);
      await open(tester);
      await tapText(tester, '0:03–0:08');
      player.at(5000);
      final view = tester.element(find.byKey(FakePlayer.viewKey));
      final seeks = player.seeks.length;
      await tester.tap(find.byTooltip(l10n.practiceLoopMenu));
      await tester.pumpAndSettle();
      for (final size in const [Size(800, 400), Size(400, 800)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.element(find.byKey(FakePlayer.viewKey)), same(view));
        expect(popup, findsOneWidget);
        expect(find.text(l10n.practiceLoopOn), findsOneWidget);
        expectVideoUncovered(tester);
      }
      expect(player.loads, 1);
      expect(player.seeks, hasLength(seeks));
      expect(player.position.value, ms(5000));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(find.byType(PracticeScreen), findsOneWidget);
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
