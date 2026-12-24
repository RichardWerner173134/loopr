import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/providers.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/chord_editor_panel.dart';
import 'package:loopr/practice/chord_lens.dart';
import 'package:loopr/practice/control_bar.dart';
import 'package:loopr/practice/practice_screen.dart';
import 'package:loopr/timeline/chord_keys.dart';
import 'package:loopr/timeline/chord_widgets.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  late FakePlayer player;
  late FakeRepository repository;
  late AppLocalizations l10n;

  setUp(() {
    player = FakePlayer(hasView: true);
    repository = FakeRepository();
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(400, 850),
    double textScale = 1,
    bool hasVideo = true,
  }) async {
    for (final (position, root) in [(2000, 'A'), (10000, 'D'), (14000, 'E')]) {
      await repository.saveChord(
        ChordEvent(
          songId: 1,
          position: ms(position),
          chord: ChordSymbol(root, ChordQuality.minor),
        ),
      );
    }
    if (!hasVideo) player = FakePlayer();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = const FakeViewPadding(bottom: 48)
      ..viewPadding = const FakeViewPadding(bottom: 48);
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
          home: PracticeScreen(song: hasVideo ? youTubeSong() : localSong()),
        ),
      ),
    );
    await tester.pump();
    player.becomeReady();
    await tester.pumpAndSettle();
    l10n = AppLocalizations.of(tester.element(find.byType(PracticeScreen)));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder key(String text) =>
      find.descendant(of: find.byType(ChordKeys), matching: find.text(text));

  Future<void> edit(WidgetTester tester, int index) async {
    final timeline = tester.widget<SheetTimeline>(find.byType(SheetTimeline));
    timeline.onChordTap!(timeline.chords[index]);
    await tester.pumpAndSettle();
  }

  List<String> stored() => [
    for (final chord in repository.chords.sorted)
      '${chord.chord.label} ${chord.position.inMilliseconds}',
  ];

  testWidgets('the sounding chord changes with three taps', (tester) async {
    await open(tester);
    player.at(3000);
    await tester.pump();
    await tap(
      tester,
      find.descendant(
        of: find.byType(ChordDisplay),
        matching: find.byIcon(Icons.edit_outlined),
      ),
    );
    expect(find.byType(ControlBar), findsNothing);
    await tap(tester, key('F'));
    await tap(tester, key('#'));
    await tap(tester, key('m7'));
    expect(stored().first, 'F#m7 2000');
    await tap(tester, find.text(l10n.practiceChordBefore('Am', '0:02,0')));
    expect(stored().first, 'Am 2000');
    await tap(tester, find.text(l10n.practiceChordDone));
    expect(find.byType(ControlBar), findsOneWidget);
  });

  testWidgets('time moves by steps and by dragging the lens', (tester) async {
    await open(tester);
    await edit(tester, 1);
    await tap(tester, find.text(l10n.practiceChordTime));
    await tap(tester, find.text(l10n.practiceChordStepBack));
    await tap(tester, find.text(l10n.practiceChordStepLarge));
    expect(stored()[1], 'Dm 10400');
    await tester.drag(find.byType(ChordLens), const Offset(100, 0));
    await tester.pumpAndSettle();
    final dragged = repository.chords.sorted[1].position;
    expect(dragged, greaterThan(ms(11000)));
    expect(dragged, lessThan(ms(12200)));
    expect(stored().first, 'Am 2000');
    expect(stored().last, 'Em 14000');
  });

  testWidgets('the passage repeats and leaves the own loop alone', (
    tester,
  ) async {
    await open(tester);
    await edit(tester, 1);
    await tap(tester, find.text(l10n.practiceChordPassage));
    expect(player.seeks.last, ms(10000));
    player.at(14000);
    await tester.pump();
    expect(player.seeks.last, ms(10000));
    await tap(tester, find.text(l10n.practiceChordTime));
    player.at(11000);
    await tester.pump();
    expect(player.seeks.last, ms(9000));
    await tap(tester, find.byTooltip(l10n.practiceChordNext));
    expect(player.seeks.last, ms(13000));
    final pauses = player.pauses;
    await tap(tester, find.text(l10n.practiceChordDone));
    expect(player.pauses, greaterThan(pauses));
    expect(repository.loops.rows, isEmpty);
  });

  testWidgets('music that was playing goes on afterwards', (tester) async {
    await open(tester);
    await tap(tester, find.byTooltip(l10n.practicePlay));
    await edit(tester, 0);
    expect(player.state.value.status, isNot(PlayerStatus.playing));
    await tap(tester, find.text(l10n.practiceChordDone));
    expect(player.state.value.status, PlayerStatus.playing);
  });

  testWidgets('deleting closes the editor and can be undone', (tester) async {
    await open(tester);
    await edit(tester, 1);
    await tap(tester, find.text(l10n.commonDelete));
    expect(find.byType(ControlBar), findsOneWidget);
    expect(stored(), hasLength(2));
    await tap(tester, find.text(l10n.practiceUndo));
    expect(stored()[1], 'Dm 10000');
  });

  testWidgets('back closes the editor, not the song', (tester) async {
    await open(tester);
    await edit(tester, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ChordEditorPanel), findsNothing);
    expect(find.byType(PracticeScreen), findsOneWidget);
  });

  for (final size in const [
    Size(320, 568),
    Size(400, 850),
    Size(800, 360),
    Size(1200, 800),
  ]) {
    for (final hasVideo in [true, false]) {
      testWidgets('fits $size, video $hasVideo', (tester) async {
        await open(tester, size: size, textScale: 2, hasVideo: hasVideo);
        await edit(tester, 1);
        final lens = tester.getRect(find.byType(ChordLens));
        final panel = tester.getRect(find.byType(ChordEditorPanel));
        expect(lens.height, ChordLens.height);
        expect(lens.overlaps(panel), isFalse);
        await tap(tester, key('aug'));
        expect(stored()[1], 'Daug 10000');
        await tap(tester, find.text(l10n.practiceChordTime));
        await tap(tester, find.text(l10n.practiceChordStep));
        expect(stored()[1], 'Daug 10100');
        final done = find.text(l10n.practiceChordDone);
        await tester.ensureVisible(done);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(done).bottom,
          lessThanOrEqualTo(size.height - 48),
        );
        await tap(tester, done);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
