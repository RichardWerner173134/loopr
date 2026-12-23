# Loopr: areas and contracts

Code and comments are English. The app is dark-first Material 3
with large touch targets (at least 56 dp for playback controls).

Contract files, not edited by a single area: `lib/domain/models.dart`,
`lib/player/player_port.dart`, `lib/data/song_repository.dart`, `lib/app/providers.dart`,
the public constructors in `lib/timeline/`, `lib/practice/practice_screen.dart` and
`lib/library/library_screen.dart`, plus `pubspec.yaml`.

- **Player** owns `lib/player/`, `android/`, `test/player/`. Provides
  `PlayerPort createPlayer(MediaSource)` in `lib/player/create_player.dart` and
  `PlatformMediaImport implements MediaImport` in `lib/player/platform_media_import.dart`.
- **Data and library** owns `lib/data/`, `lib/library/`, `test/data/`, `test/library/`. Provides
  `DriftSongRepository.open()` in `lib/data/drift_song_repository.dart`.
- **Timeline** owns `lib/timeline/`, `test/timeline/`.
- **Practice** owns `lib/practice/`, `test/practice/`. Loop logic lives here, on top of
  `PlayerPort.position` and `seek`.
- **Integration** owns `lib/main.dart`, `lib/app/`, `integration_test/`, `pubspec.yaml`.

Import Material from `package:material_ui/material_ui.dart`; `package:flutter/material.dart` is deprecated.

## Localization

- No user-visible text in Dart code, including tooltips, semantics labels and errors. Use
  `AppLocalizations.of(context).key`, with ARB placeholders and plurals for variable parts.
- German is the only and the template language: `lib/l10n/app_de.arb`. A new language is one
  more file, such as `app_en.arb`. Chord symbols and song titles are data, not translated.
- All areas share this file. Prefix keys by area: `library…`, `practice…`, `timeline…`,
  `player…`, `common…`. Change it only with small targeted edits, never rewrite it, then run
  `flutter gen-l10n`. Generated files are not edited by hand.
- `PlayerPort` and the repository return codes, not text; the UI translates them.

## Code style

No comments in code, including doc comments. Clear names and small functions carry the meaning.
Exception: one short line where a workaround would otherwise look like a mistake.

## Contract rules

- `LocalSource.uri` is a persistable `content://` URI. `id` is null until stored. Loop start < end.
- A chord sounds until the next one. Roots use international names (B is the German H).
- One `PlayerPort` plays one source; `load` is called once. Commands never throw, failures appear
  in `state`. Commands before ready are queued. Duration is zero while unknown.
- `position` updates at least every 100 ms while playing. `seek` clamps and keeps play/pause.
  `setSpeed` snaps to the nearest available speed and keeps the pitch.
- `buildView` is null for audio. The YouTube view stays visible, at least 200x200, uncovered.
- `pickFile` is null on cancel; file access survives a restart. Launch text is delivered once.
- Watch streams emit on listen and on change, sorted by position; songs by last opened or added.
- `save*` inserts when `id` is null, otherwise updates. `addSong` returns the id of an existing
  source. Deleting a song deletes its markers, loops and chords.
- `SheetTimeline` only reports gestures; drag callbacks fire once, at the end.

## Loops bound to markers

- Each loop edge is either bound (`startMarkerId` / `endMarkerId`) or a free position. A bound edge
  stores only the marker id; the repository resolves `start` and `end` from the marker on read.
- `watchLoops` also emits when a bound marker moves. If markers cross, the emitted edges and their ids
  are swapped so that start <= end. Loops shorter than 200 ms cannot be active.
- A bound edge and its marker are one point: moving the edge means saving the marker.
- Deleting a marker turns its bound edges into free positions at the marker's last place.

## Practice screen

- One layout in `lib/practice/practice_layout.dart`: header, video and chords (beside in landscape),
  `SheetTimeline` over several rows in the remaining space, `ControlBar` at the bottom.
- The header shows `TimelinePositionLabel` and `TimelineZoomButton`. They and `SheetTimeline` share the
  `SheetTimelineController` that the screen creates and disposes.
- `ControlBar` has two rows: "Zurück zu" and loop as `SplitPill`s, below them Marke, the transport group
  (-5 s, play, +5 s) and Akkord. The transport group stays one unit. Wide landscape screens put all in one row.
- A pill acts on tap, its arrow opens the list as a `ListPanel` above the bar. The three dots of an entry
  lead to rename, edit and delete.
- Sheets open in the nested navigator of `SheetHost` and never cover the video. `PopupReach` decides
  whether a sheet may cover the bar.
- Colours of bar and lists come from `BarColors`, derived from the colour scheme.

## Screens and sheets

- Every screen, sheet and dialog keeps its content clear of the system navigation bar, with
  3-button navigation too. `useSafeArea` of `showModalBottomSheet` does not cover the bottom:
  wrap the content in `SafeArea`. Each new sheet gets a widget test with a bottom inset of 48.
- At most one popup is open at any time: open every sheet, dialog, menu and system dialog through `PopupHost`.

## Timeline following

- The song wraps over several rows, each one thin line: chords above, markers and loop handles below.
- The row of the playhead is large, all others are slim. `SheetViewport.emphasis` moves between two rows
  in a short animation, the total height stays constant. It never changes while a finger rests on the
  sheet or a fling runs.
- While playing, the playhead runs through the rows from left to right and the sheet scrolls only at a
  row change, once the next row would be hidden. The large row and two slim ones fit from 240 dp on.
- Frequent chords give shorter time per row and more row height, decided when the song is laid out.
- Touch priority: above the line chords win, below it the nearest sign, on a tie the loop handle.
- Playback frames repaint only `PlayheadPainter`, which also draws the sounding chord.
- Scrolling by hand stops following, without a timer. Pressing play or "Zum Cursor" starts it again.
