import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/providers.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/l10n/app_localizations_de.dart';
import 'package:loopr/library/library_files.dart';
import 'package:loopr/library/library_screen.dart';
import 'package:loopr/library/youtube_info.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/practice_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

const _videoId = 'dQw4w9WgXcQ';
const _link = 'https://www.youtube.com/watch?v=$_videoId';
final _l10n = AppLocalizationsDe();

Song _song(int id, String title, MediaSource source) =>
    Song(id: id, title: title, source: source, addedAt: DateTime(2026));

final _blues = _song(
  1,
  'Blues',
  const LocalSource(uri: 'content://1', hasVideo: false),
);
final _lesson = _song(
  2,
  'Lektion',
  const LocalSource(uri: 'content://2', hasVideo: true),
);
final _clip = _song(3, 'Clip', const YouTubeSource(_videoId));

void main() {
  late FakeSongRepository repository;
  late FakeLibraryFiles libraryFiles;
  late FakeMediaImport mediaImport;
  late YouTubeLookup lookUp;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpLibrary(
    WidgetTester tester, {
    List<Song> songs = const [],
    List<Folder> folders = const [],
    double textScale = 1,
  }) async {
    repository = FakeSongRepository(songs, folders);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songRepositoryProvider.overrideWithValue(repository),
          mediaImportProvider.overrideWithValue(mediaImport),
          libraryFilesProvider.overrideWithValue(libraryFiles),
          youTubeLookupProvider.overrideWithValue(lookUp),
          playerFactoryProvider.overrideWithValue((_) => FakePlayer()),
        ],
        child: MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const LibraryScreen(),
        ),
      ),
    );
    await settle(tester);
  }

  setUp(() {
    mediaImport = FakeMediaImport();
    libraryFiles = FakeLibraryFiles();
    lookUp = (_) async => null;
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> openLinkDialog(WidgetTester tester) async {
    await tap(tester, find.byTooltip(_l10n.libraryAdd));
    await tap(tester, find.text(_l10n.libraryAddYouTube));
  }

  Future<void> confirmAdd(WidgetTester tester) =>
      tap(tester, find.widgetWithText(FilledButton, _l10n.libraryAddConfirm));

  Finder field(String label) => find.widgetWithText(TextField, label);

  Song openedSong(WidgetTester tester) =>
      tester.widget<PracticeScreen>(find.byType(PracticeScreen)).song;

  testWidgets('add sheet stays above a 48 dp navigation bar', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568)
      ..padding = const FakeViewPadding(bottom: 48)
      ..viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryAdd));
    final options = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(ListTile),
    );
    expect(options, findsNWidgets(3));
    expect(tester.getRect(options.last).bottom, lessThanOrEqualTo(520));
  });

  testWidgets('songs move to an empty library and back out', (tester) async {
    await pumpLibrary(
      tester,
      songs: [
        Song(
          id: 1,
          title: 'Misty',
          source: const YouTubeSource('abc'),
          addedAt: DateTime(2026),
        ),
      ],
    );
    await tap(tester, find.byTooltip(_l10n.libraryMenu));
    await tap(tester, find.text(_l10n.libraryExport));
    expect(find.text(_l10n.libraryExported(1)), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    mediaImport = FakeMediaImport();
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryMenu));
    expect(find.text(_l10n.libraryExport), findsNothing);
    await tap(tester, find.text(_l10n.libraryImport));
    expect(find.text('Misty'), findsOneWidget);
    expect(find.text(_l10n.libraryImported(1)), findsOneWidget);
    await tap(tester, find.text(_l10n.practiceUndo));
    expect(find.text('Misty'), findsNothing);
  });

  testWidgets('a foreign file is refused calmly', (tester) async {
    libraryFiles.content = 'hallo';
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryMenu));
    await tap(tester, find.text(_l10n.libraryImport));
    expect(find.text(_l10n.libraryImportUnreadable), findsOneWidget);
  });

  testWidgets('empty library explains how to start', (tester) async {
    await pumpLibrary(tester);
    expect(find.text(_l10n.libraryEmptyTitle), findsOneWidget);
    expect(find.text(_l10n.libraryEmptyBody), findsOneWidget);
  });

  testWidgets('lists title and source type', (tester) async {
    await pumpLibrary(tester, songs: [_blues, _lesson, _clip]);
    for (final text in ['Blues', 'Lektion', 'Clip']) {
      expect(find.text(text), findsOneWidget);
    }
    for (final label in [
      _l10n.librarySourceAudio,
      _l10n.librarySourceVideo,
      _l10n.librarySourceYouTube,
    ]) {
      expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
    }
  });

  testWidgets('tapping a song marks it opened and opens it', (tester) async {
    await pumpLibrary(tester, songs: [_blues]);
    await tap(tester, find.text('Blues'));
    expect(repository.openedIds, [1]);
    expect(openedSong(tester).id, 1);
  });

  testWidgets('double tapping a song opens it once', (tester) async {
    await pumpLibrary(tester, songs: [_blues]);
    await tester.tap(find.text('Blues'));
    await tester.tap(find.text('Blues'), warnIfMissed: false);
    await settle(tester);
    expect(repository.openedIds, [1]);
  });

  testWidgets('adds a picked file and opens it', (tester) async {
    mediaImport.pickedMedia = PickedMedia(
      source: _blues.source as LocalSource,
      displayName: 'Mein Blues.mp3',
    );
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryAdd));
    await tap(tester, find.text(_l10n.libraryAddFile));
    expect(openedSong(tester).title, 'Mein Blues');
    expect(openedSong(tester).id, 1);
  });

  testWidgets('cancelling the file picker adds nothing', (tester) async {
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryAdd));
    await tap(tester, find.text(_l10n.libraryAddFile));
    expect(repository.songs, isEmpty);
    expect(find.byType(PracticeScreen), findsNothing);
  });

  testWidgets('reports a failing file picker', (tester) async {
    mediaImport.pickError = StateError('picker failed');
    await pumpLibrary(tester);
    await tap(tester, find.byTooltip(_l10n.libraryAdd));
    await tap(tester, find.text(_l10n.libraryAddFile));
    expect(tester.takeException(), isStateError);
    expect(find.text(_l10n.libraryActionFailed), findsOneWidget);
  });

  testWidgets('invalid link shows an inline error until edited', (
    tester,
  ) async {
    await pumpLibrary(tester);
    await openLinkDialog(tester);
    await tester.enterText(
      field(_l10n.libraryLinkLabel),
      'https://vimeo.com/1',
    );
    await confirmAdd(tester);
    expect(find.text(_l10n.libraryLinkInvalid), findsOneWidget);
    expect(repository.songs, isEmpty);

    await tester.enterText(field(_l10n.libraryLinkLabel), _link);
    await settle(tester);
    expect(find.text(_l10n.libraryLinkInvalid), findsNothing);
  });

  testWidgets('adds a YouTube link with a custom title', (tester) async {
    await pumpLibrary(tester);
    await openLinkDialog(tester);
    await tester.enterText(field(_l10n.libraryLinkLabel), _link);
    await tester.enterText(field(_l10n.libraryTitleLabel), ' Solo ');
    await confirmAdd(tester);
    expect(openedSong(tester).title, 'Solo');
    expect(openedSong(tester).source, const YouTubeSource(_videoId));
  });

  testWidgets('uses a default title and opens an existing video', (
    tester,
  ) async {
    await pumpLibrary(tester);
    await openLinkDialog(tester);
    await tester.enterText(field(_l10n.libraryLinkLabel), _link);
    await confirmAdd(tester);
    expect(openedSong(tester).title, startsWith('YouTube-Video vom '));

    mediaImport.shared.add(_link);
    await settle(tester);
    await tap(tester, find.text(_l10n.libraryOpenExisting));
    expect(repository.songs, hasLength(1));
    expect(openedSong(tester).id, 1);
  });

  testWidgets('a shared link replaces the open song with a prefilled dialog', (
    tester,
  ) async {
    await pumpLibrary(tester, songs: [_blues]);
    await tap(tester, find.text('Blues'));
    mediaImport.shared.add('Schau mal: https://youtu.be/$_videoId?si=x');
    await settle(tester);
    expect(find.byType(PracticeScreen), findsNothing);
    expect(find.text('https://youtu.be/$_videoId'), findsOneWidget);
    await confirmAdd(tester);
    expect(openedSong(tester).source, const YouTubeSource(_videoId));
  });

  testWidgets('text shared at launch opens the dialog', (tester) async {
    mediaImport.shared.add(_link);
    await pumpLibrary(tester);
    expect(find.text('https://youtu.be/$_videoId'), findsOneWidget);
  });

  testWidgets('shared text without a link shows a message', (tester) async {
    await pumpLibrary(tester);
    mediaImport.shared.add('Hallo');
    await settle(tester);
    expect(find.text(_l10n.librarySharedInvalid), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('renames a song and rejects an empty title', (tester) async {
    await pumpLibrary(tester, songs: [_blues]);
    await tap(tester, find.byTooltip(_l10n.librarySongMenu('Blues')));
    await tap(tester, find.text(_l10n.libraryEdit));
    final save = find.widgetWithText(FilledButton, _l10n.commonSave);

    await tester.enterText(field(_l10n.libraryTitleLabel), '  ');
    await settle(tester);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(field(_l10n.libraryTitleLabel), 'Rock');
    await settle(tester);
    await tap(tester, save);
    expect(find.text('Rock'), findsOneWidget);
    expect(find.text('Blues'), findsNothing);
  });

  testWidgets('deletes only after confirmation', (tester) async {
    await pumpLibrary(tester, songs: [_blues]);
    Future<void> chooseDelete() async {
      await tap(tester, find.byTooltip(_l10n.librarySongMenu('Blues')));
      await tap(tester, find.text(_l10n.commonDelete));
    }

    await chooseDelete();
    await tap(tester, find.text(_l10n.commonCancel));
    expect(repository.songs, hasLength(1));

    await chooseDelete();
    await tap(tester, find.widgetWithText(FilledButton, _l10n.commonDelete));
    expect(find.text(_l10n.libraryEmptyTitle), findsOneWidget);
  });

  testWidgets('reports a failed change', (tester) async {
    await pumpLibrary(tester, songs: [_blues]);
    repository.failWrites = true;
    await tap(tester, find.byTooltip(_l10n.librarySongMenu('Blues')));
    await tap(tester, find.text(_l10n.commonDelete));
    await tap(tester, find.widgetWithText(FilledButton, _l10n.commonDelete));
    expect(tester.takeException(), isStateError);
    expect(find.text(_l10n.libraryActionFailed), findsOneWidget);
    expect(find.text('Blues'), findsOneWidget);
  });

  group('at most one popup', () {
    int popups(WidgetTester tester) =>
        find.byType(BottomSheet, skipOffstage: false).evaluate().length +
        find.byType(Dialog, skipOffstage: false).evaluate().length +
        find
            .text(_l10n.libraryMove, skipOffstage: false)
            .evaluate()
            .where((element) => element.widget is Text)
            .length;

    Future<void> tapAtOnce(WidgetTester tester, List<Finder> targets) async {
      for (final target in targets) {
        await tester.tap(target, warnIfMissed: false);
      }
      await settle(tester);
    }

    Future<void> openRename(WidgetTester tester) async {
      await tap(tester, find.byTooltip(_l10n.librarySongMenu('Blues')));
      await tap(tester, find.text(_l10n.libraryEdit));
    }

    testWidgets('tapping plus repeatedly', (tester) async {
      await pumpLibrary(tester);
      final add = find.byTooltip(_l10n.libraryAdd);
      await tapAtOnce(tester, [add, add, add]);
      expect(popups(tester), 1);
    });

    testWidgets('tapping plus and song options at once', (tester) async {
      await pumpLibrary(tester, songs: [_blues]);
      final add = find.byTooltip(_l10n.libraryAdd);
      final options = find.byTooltip(_l10n.librarySongMenu('Blues'));
      await tapAtOnce(tester, [add, options]);
      expect(popups(tester), 1);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(popups(tester), 0);
      await tapAtOnce(tester, [options, options]);
      expect(popups(tester), 1);
    });

    testWidgets('choosing a source twice opens one dialog', (tester) async {
      await pumpLibrary(tester);
      await tap(tester, find.byTooltip(_l10n.libraryAdd));
      final option = find.text(_l10n.libraryAddYouTube);
      await tapAtOnce(tester, [option, option]);
      expect(find.byType(LibraryScreen), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('a song does not open over a popup', (tester) async {
      await pumpLibrary(tester, songs: [_blues]);
      await tapAtOnce(tester, [
        find.byTooltip(_l10n.libraryAdd),
        find.text('Blues'),
      ]);
      expect(popups(tester), 1);
      expect(find.byType(PracticeScreen), findsNothing);
    });

    testWidgets('a popup does not open while a song opens', (tester) async {
      await pumpLibrary(tester, songs: [_blues, _lesson]);
      await tapAtOnce(tester, [
        find.text('Blues'),
        find.byTooltip(_l10n.libraryAdd),
        find.text('Lektion'),
      ]);
      final screens = find.byType(PracticeScreen, skipOffstage: false);
      expect(popups(tester) + screens.evaluate().length, 1);
    });

    testWidgets('the file picker opens once', (tester) async {
      final picker = mediaImport.openPicker = Completer();
      await pumpLibrary(tester);
      await tap(tester, find.byTooltip(_l10n.libraryAdd));
      await tap(tester, find.text(_l10n.libraryAddFile));
      await tap(tester, find.byTooltip(_l10n.libraryAdd));
      expect(popups(tester), 0);
      expect(mediaImport.picks, 1);
      picker.complete(null);
      await settle(tester);
      await tap(tester, find.byTooltip(_l10n.libraryAdd));
      expect(popups(tester), 1);
    });

    testWidgets('a shared link wins over an open file picker', (tester) async {
      final picker = mediaImport.openPicker = Completer();
      await pumpLibrary(tester);
      await tap(tester, find.byTooltip(_l10n.libraryAdd));
      await tap(tester, find.text(_l10n.libraryAddFile));
      mediaImport.shared.add(_link);
      await settle(tester);
      picker.complete(
        PickedMedia(
          source: _blues.source as LocalSource,
          displayName: 'Blues.mp3',
        ),
      );
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
      expect(repository.songs, isEmpty);
    });

    testWidgets('a shared link replaces a popup without input', (tester) async {
      await pumpLibrary(tester, songs: [_blues]);
      await openRename(tester);
      mediaImport.shared.add(_link);
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('https://youtu.be/$_videoId'), findsOneWidget);
    });

    testWidgets('a shared link waits for typed input', (tester) async {
      await pumpLibrary(tester, songs: [_blues]);
      await openRename(tester);
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Rock');
      mediaImport.shared.add(_link);
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Rock'), findsOneWidget);
      expect(find.text(_l10n.librarySharedWaiting), findsOneWidget);
      await tap(tester, find.text(_l10n.commonSave));
      expect(repository.songs.single.title, 'Rock');
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('https://youtu.be/$_videoId'), findsOneWidget);
    });

    testWidgets('a shared link waits for a half typed link', (tester) async {
      await pumpLibrary(tester);
      await openLinkDialog(tester);
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Solo');
      mediaImport.shared.add(_link);
      await settle(tester);
      expect(find.text('Solo'), findsOneWidget);
      await tap(tester, find.byTooltip(_l10n.commonCancel));
      expect(find.text('Solo'), findsNothing);
      expect(find.text('https://youtu.be/$_videoId'), findsOneWidget);
    });

    testWidgets('a shared link waits for a name typed while practising', (
      tester,
    ) async {
      await pumpLibrary(tester, songs: [_blues]);
      await tap(tester, find.text('Blues'));
      await tap(tester, find.text(_l10n.practiceMarker));
      await tap(tester, find.text(_l10n.practiceMarkerName));
      await tester.enterText(find.byType(TextField), 'Refrain');
      mediaImport.shared.add(_link);
      await settle(tester);
      expect(find.text('Refrain'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tap(tester, find.byTooltip(_l10n.commonSave));
      await settle(tester);
      expect(find.byType(PracticeScreen), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
    });
  });

  group('folders', () {
    const guitar = Folder(id: 1, name: 'Gitarre');
    const picking = Folder(id: 2, name: 'Fingerpicking', parentId: 1);
    Song song(int id, String title, {String? artist, int? folderId}) => Song(
      id: id,
      title: title,
      source: YouTubeSource('video$id'),
      addedAt: DateTime(2026),
      artist: artist,
      folderId: folderId,
    );
    final songs = [
      song(1, 'Wonderwall', artist: 'Oasis', folderId: 2),
      song(2, 'Blackbird', artist: 'The Beatles', folderId: 1),
      song(3, 'Dust', artist: 'Kansas', folderId: 1),
      song(4, 'Oasis-Medley'),
    ];

    Future<void> pump(WidgetTester tester) =>
        pumpLibrary(tester, songs: songs, folders: [guitar, picking]);

    Map<String, int?> places() => {
      for (final song in repository.songs) song.title: song.folderId,
    };

    Future<void> goBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await settle(tester);
    }

    testWidgets('stay out of the way until there is one', (tester) async {
      await pumpLibrary(tester, songs: [_blues]);
      expect(find.byTooltip(_l10n.libraryNewFolder), findsNothing);
      expect(find.text(_l10n.librarySelect), findsNothing);
    });

    testWidgets('open on tap and close with back', (tester) async {
      await pump(tester);
      expect(find.text('Oasis-Medley'), findsOneWidget);
      expect(find.text('Blackbird'), findsNothing);
      expect(find.text(_l10n.librarySongCount(3)), findsOneWidget);
      await tap(tester, find.text('Gitarre'));
      expect(find.text('Blackbird'), findsOneWidget);
      await tap(tester, find.text('Fingerpicking'));
      expect(find.text('Wonderwall'), findsOneWidget);
      await goBack(tester);
      expect(find.text('Blackbird'), findsOneWidget);
      await tap(tester, find.byTooltip(_l10n.libraryFolderBack));
      expect(find.text('Oasis-Medley'), findsOneWidget);
    });

    testWidgets('are created where you are', (tester) async {
      await pump(tester);
      await tap(tester, find.text('Gitarre'));
      await tap(tester, find.byTooltip(_l10n.libraryNewFolder));
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Riffs');
      await settle(tester);
      await tap(tester, find.text(_l10n.commonSave));
      expect(repository.folders.last.parentId, 1);
      expect(find.text('Riffs'), findsOneWidget);
    });

    testWidgets('search finds title and artist in every folder', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField), 'oasis');
      await settle(tester);
      expect(find.text('Wonderwall'), findsOneWidget);
      expect(find.text('Gitarre › Fingerpicking'), findsOneWidget);
      expect(find.text('Oasis-Medley'), findsOneWidget);
      expect(find.text('Blackbird'), findsNothing);
      await tap(tester, find.text('Wonderwall'));
      expect(openedSong(tester).id, 1);
      await goBack(tester);
      expect(find.text('Wonderwall'), findsOneWidget);
      await goBack(tester);
      expect(find.text('Gitarre'), findsOneWidget);
    });

    testWidgets('move two songs with one tap and undo it', (tester) async {
      await pump(tester);
      await tap(tester, find.text('Gitarre'));
      await tap(tester, find.text(_l10n.librarySelect));
      await tap(tester, find.text('Blackbird'));
      await tap(tester, find.text('Dust'));
      expect(find.text(_l10n.librarySelectedCount(2)), findsOneWidget);
      await tap(tester, find.text(_l10n.libraryMove));
      expect(find.text(_l10n.libraryTargetIsHere), findsOneWidget);
      await tap(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Fingerpicking'),
        ),
      );
      expect(places(), containsPair('Blackbird', 2));
      expect(places(), containsPair('Dust', 2));
      expect(find.text(_l10n.libraryMoved('Fingerpicking')), findsOneWidget);
      await tap(tester, find.text(_l10n.libraryUndo));
      expect(places(), containsPair('Blackbird', 1));
    });

    testWidgets('a folder cannot be moved into itself', (tester) async {
      await pump(tester);
      await tap(tester, find.byTooltip(_l10n.librarySongMenu('Gitarre')));
      await tap(tester, find.text(_l10n.libraryMove));
      expect(find.text(_l10n.libraryTargetIsChosen), findsNWidgets(2));
      await tap(tester, find.text('Fingerpicking'));
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('copying in place names the copy', (tester) async {
      await pump(tester);
      await tap(tester, find.byTooltip(_l10n.librarySongMenu('Oasis-Medley')));
      await tap(tester, find.text(_l10n.libraryCopy));
      await tap(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(_l10n.libraryTitle),
        ),
      );
      expect(find.text('Oasis-Medley (Kopie)'), findsOneWidget);
    });

    testWidgets('moving into a new folder', (tester) async {
      await pump(tester);
      await tester.longPress(find.text('Oasis-Medley'));
      await settle(tester);
      await tap(tester, find.text(_l10n.libraryMove));
      await tap(tester, find.text(_l10n.libraryNewFolder));
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Band');
      await settle(tester);
      await tap(tester, find.text(_l10n.commonSave));
      expect(places()['Oasis-Medley'], repository.folders.last.id);
      expect(find.text(_l10n.libraryMoved('Band')), findsOneWidget);
    });

    testWidgets('delete with content after asking, then undo', (tester) async {
      await pump(tester);
      await tap(tester, find.byTooltip(_l10n.librarySongMenu('Gitarre')));
      await tap(tester, find.text(_l10n.commonDelete));
      expect(
        find.text(_l10n.libraryDeleteFolderBody('Gitarre', 3)),
        findsOneWidget,
      );
      await tap(tester, find.widgetWithText(FilledButton, _l10n.commonDelete));
      expect(find.text('Gitarre'), findsNothing);
      await tap(tester, find.text(_l10n.libraryUndo));
      expect(find.text('Gitarre'), findsOneWidget);
    });

    testWidgets('selection fits a small phone above the navigation bar', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568)
        ..padding = const FakeViewPadding(bottom: 48)
        ..viewPadding = const FakeViewPadding(bottom: 48);
      addTearDown(tester.view.reset);
      await pumpLibrary(
        tester,
        songs: songs,
        folders: [guitar, picking],
        textScale: 2,
      );
      await tester.longPress(find.text('Gitarre'));
      await settle(tester);
      final move = find.text(_l10n.libraryMove);
      expect(tester.getRect(move).bottom, lessThan(520));
      await tap(tester, move);
      final create = find.text(_l10n.libraryNewFolder);
      await tester.ensureVisible(create);
      expect(tester.getRect(create).bottom, lessThan(520));
      expect(tester.takeException(), isNull);
    });
  });

  group('YouTube suggestions', () {
    const info = (title: 'Oasis - Wonderwall (Video)', channel: 'OasisVEVO');

    testWidgets('fill the name and offer the artist', (tester) async {
      lookUp = (_) async => info;
      await pumpLibrary(tester);
      await openLinkDialog(tester);
      await tester.enterText(field(_l10n.libraryLinkLabel), _link);
      await settle(tester);
      expect(find.text(info.title), findsOneWidget);
      expect(find.text(_l10n.libraryTitleSuggested), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'Oasis'));
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Wonderwall');
      await tester.enterText(field(_l10n.libraryNoteLabel), 'Kapo 2');
      await confirmAdd(tester);
      final song = openedSong(tester);
      expect(
        (song.title, song.artist, song.note),
        ('Wonderwall', 'Oasis', 'Kapo 2'),
      );
    });

    testWidgets('never replace a typed name', (tester) async {
      final answer = Completer<YouTubeInfo?>();
      lookUp = (_) => answer.future;
      await pumpLibrary(tester);
      await openLinkDialog(tester);
      await tester.enterText(field(_l10n.libraryLinkLabel), _link);
      await settle(tester);
      expect(find.text(_l10n.libraryTitleLoading), findsOneWidget);
      await tester.enterText(field(_l10n.libraryTitleLabel), 'Mein Name');
      answer.complete(info);
      await settle(tester);
      expect(find.text('Mein Name'), findsOneWidget);
      expect(find.text(info.title), findsNothing);
    });

    testWidgets('are skipped for a video that is already there', (
      tester,
    ) async {
      await pumpLibrary(tester, songs: [_clip]);
      await openLinkDialog(tester);
      await tester.enterText(field(_l10n.libraryLinkLabel), _link);
      await settle(tester);
      expect(find.text(_l10n.libraryAlreadyThere('Clip')), findsOneWidget);
      await tap(tester, find.text(_l10n.libraryOpenExisting));
      expect(openedSong(tester).id, 3);
    });
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpLibrary(tester, songs: [_blues, _clip], textScale: 2);
    await openLinkDialog(tester);
    expect(tester.takeException(), isNull);
  });
}
