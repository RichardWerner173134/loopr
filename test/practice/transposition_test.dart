import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/providers.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/practice/control_bar.dart';
import 'package:loopr/practice/practice_controller.dart';
import 'package:loopr/practice/practice_screen.dart';
import 'package:loopr/practice/version_switch.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

const major = ChordQuality.major;
const minor = ChordQuality.minor;

void main() {
  late FakePlayer player;
  late FakeRepository repository;
  final l10n = lookupAppLocalizations(const Locale('de'));

  Future<void> write(List<ChordSymbol> chords) async {
    for (final (index, chord) in chords.indexed) {
      await repository.saveChord(
        ChordEvent(songId: 1, position: ms(index * 4000), chord: chord),
      );
    }
  }

  const songInA = [
    ...[ChordSymbol('A', major), ChordSymbol('E', major)],
    ...[ChordSymbol('F#', minor), ChordSymbol('D', major)],
  ];
  const songInC = [
    ...[ChordSymbol('C', major), ChordSymbol('G', major)],
    ...[ChordSymbol('A', minor), ChordSymbol('F', major)],
  ];

  List<String> stored() => [
    for (final event in repository.chords.sorted) event.chord.label,
  ];

  group('controller', () {
    late PracticeController controller;
    late List<StorageFailure> failures;

    setUp(() async {
      player = FakePlayer();
      repository = FakeRepository();
      failures = [];
      await write(songInA);
      controller = PracticeController(
        song: localSong(),
        playerFactory: (_) => player,
        repository: repository,
        onStorageFailure: failures.add,
      );
      await pumpEventQueue();
      player.becomeReady();
    });
    tearDown(() => controller.dispose());

    List<String> shown() => [
      for (final event in controller.chords) event.chord.label,
    ];

    test('shows the other version and keeps what was written', () async {
      controller
        ..setWrittenVersion(ChordVersion.original)
        ..transposeBy(3);
      expect(shown(), ['C', 'G', 'Am', 'F']);
      expect(controller.shownVersion, ChordVersion.mine);
      controller.showVersion(ChordVersion.original);
      expect(shown(), ['A', 'E', 'F#m', 'D']);
      await pumpEventQueue();
      expect(stored(), ['A', 'E', 'F#m', 'D']);
      expect(
        repository.transpositions.last,
        const Transposition(
          written: ChordVersion.original,
          shown: ChordVersion.original,
          semitones: 3,
        ),
      );
    });

    test('chords entered in the other version are converted back', () async {
      controller
        ..setWrittenVersion(ChordVersion.original)
        ..transposeBy(3);
      await controller.addChord(ms(20000), const ChordSymbol('C', major));
      await controller.changeChord(
        repository.chords.sorted.first.id!,
        const ChordSymbol('G', major),
      );
      expect(stored(), ['E', 'E', 'F#m', 'D', 'A']);
      expect(shown(), ['G', 'G', 'Am', 'F', 'C']);
    });

    test('a chord counts in the version it was picked in', () async {
      controller
        ..setWrittenVersion(ChordVersion.original)
        ..transposeBy(3)
        ..showVersion(ChordVersion.original);
      await controller.addChord(
        ms(20000),
        const ChordSymbol('C', major),
        version: ChordVersion.mine,
      );
      expect(stored().last, 'A');
    });

    test('moving a chord leaves its written name alone', () async {
      controller
        ..setWrittenVersion(ChordVersion.original)
        ..transposeBy(3);
      final shownChord = controller.chords.first;
      await controller.moveChord(shownChord.copyWith(position: ms(1000)));
      expect(stored().first, 'A');
      expect(repository.chords.sorted.first.position, ms(1000));
    });

    test('changing how it was written keeps the shown chords', () {
      controller
        ..setWrittenVersion(ChordVersion.original)
        ..transposeBy(3)
        ..setWrittenVersion(ChordVersion.mine);
      expect(shown(), ['C', 'G', 'Am', 'F']);
      expect(controller.shownVersion, ChordVersion.original);
    });

    test('a failed save falls back', () async {
      controller.setWrittenVersion(ChordVersion.original);
      await pumpEventQueue();
      repository.failWrites = true;
      controller.transposeBy(3);
      expect(shown().first, 'C');
      await pumpEventQueue();
      expect(shown().first, 'A');
      expect(failures, [StorageFailure.save]);
    });
  });

  group('screen', () {
    setUp(() {
      player = FakePlayer(hasView: true);
      repository = FakeRepository();
    });

    Future<void> open(
      WidgetTester tester, {
      Size size = const Size(400, 850),
      double textScale = 1,
      Transposition? transposition,
      bool hasVideo = true,
    }) async {
      if (!hasVideo) player = FakePlayer();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size
        ..padding = const FakeViewPadding(bottom: 48)
        ..viewPadding = const FakeViewPadding(bottom: 48);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final base = hasVideo ? youTubeSong() : localSong();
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
            home: PracticeScreen(
              song: Song(
                id: base.id,
                title: base.title,
                source: base.source,
                addedAt: base.addedAt,
                transposition: transposition,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      player.becomeReady();
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    List<String> timelineChords(WidgetTester tester) => [
      for (final event
          in tester.widget<SheetTimeline>(find.byType(SheetTimeline)).chords)
        event.chord.label,
    ];

    testWidgets('finds the original by picking the tone', (tester) async {
      await write(songInC);
      await open(tester);
      expect(find.byType(VersionSwitch), findsNothing);
      await tap(tester, find.text(l10n.practiceKey));
      await tap(tester, find.text(l10n.practiceKeyWroteMine));
      await tap(tester, find.byTooltip(l10n.practiceKeyPickTone));
      await tap(tester, find.text('A').last);
      expect(timelineChords(tester), ['A', 'E', 'F#m', 'D']);
      expect(find.text('−3 Halbtöne'), findsOneWidget);
      await tap(tester, find.text(l10n.practiceKeyDone));
      await tap(
        tester,
        find.descendant(
          of: find.byType(VersionSwitch),
          matching: find.text(l10n.practiceVersionMine),
        ),
      );
      expect(timelineChords(tester), ['C', 'G', 'Am', 'F']);
      expect(stored(), ['C', 'G', 'Am', 'F']);
    });

    testWidgets('plus moves the chords while the sheet is open', (
      tester,
    ) async {
      await write(songInA);
      await open(tester);
      await tap(tester, find.text(l10n.practiceKey));
      await tap(tester, find.text(l10n.practiceKeyWroteOriginal));
      for (var i = 0; i < 3; i++) {
        await tap(tester, find.byTooltip(l10n.practiceKeyHigher));
      }
      expect(timelineChords(tester), ['C', 'G', 'Am', 'F']);
      final sheet = tester.getRect(find.byType(BottomSheet));
      final timeline = tester.getRect(find.byType(SheetTimeline));
      expect(timeline.overlaps(sheet), isFalse);
      expect(timeline.height, greaterThanOrEqualTo(100));
      expect(tester.getRect(find.byType(ControlBar)).overlaps(sheet), isFalse);
    });

    testWidgets('undoing a deletion restores the written name', (tester) async {
      await write(songInA);
      await open(
        tester,
        transposition: const Transposition(
          written: ChordVersion.original,
          shown: ChordVersion.mine,
          semitones: 3,
        ),
      );
      final timeline = tester.widget<SheetTimeline>(find.byType(SheetTimeline));
      timeline.onChordLongPress(timeline.chords.first);
      await tester.pumpAndSettle();
      await tap(tester, find.text(l10n.commonDelete));
      expect(stored(), ['E', 'F#m', 'D']);
      await tap(tester, find.text(l10n.practiceUndo));
      expect(stored(), ['A', 'E', 'F#m', 'D']);
    });

    for (final size in const [
      Size(320, 568),
      Size(400, 850),
      Size(800, 360),
      Size(1200, 800),
    ]) {
      for (final hasVideo in [true, false]) {
        testWidgets('fits $size, video $hasVideo', (tester) async {
          await write(songInA);
          await open(
            tester,
            size: size,
            textScale: 2,
            hasVideo: hasVideo,
            transposition: const Transposition(
              written: ChordVersion.original,
              shown: ChordVersion.mine,
              semitones: 1,
            ),
          );
          expect(find.byType(VersionSwitch).hitTestable(), findsOneWidget);
          await tap(tester, find.text(l10n.practiceKey));
          expect(find.byTooltip(l10n.practiceKeyPickTone), findsOneWidget);
          await tester.ensureVisible(find.byTooltip(l10n.practiceKeyPickTone));
          await tester.pumpAndSettle();
          await tap(tester, find.byTooltip(l10n.practiceKeyPickTone));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
