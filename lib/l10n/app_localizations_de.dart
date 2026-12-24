// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Loopr';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonRename => 'Umbenennen';

  @override
  String get libraryTitle => 'Meine Songs';

  @override
  String get libraryAdd => 'Song hinzufügen';

  @override
  String get libraryAddFile => 'Datei';

  @override
  String get libraryAddFileHint => 'Audio oder Video von diesem Gerät';

  @override
  String get libraryAddYouTube => 'YouTube-Link';

  @override
  String get libraryAddYouTubeHint => 'Video zum Üben, braucht Internet';

  @override
  String get libraryEmptyTitle => 'Noch keine Songs';

  @override
  String get libraryEmptyBody =>
      'Tippe auf +, um eine Datei oder ein YouTube-Video hinzuzufügen.';

  @override
  String get librarySourceAudio => 'Audiodatei';

  @override
  String get librarySourceVideo => 'Videodatei';

  @override
  String get librarySourceYouTube => 'YouTube';

  @override
  String librarySongMenu(String title) {
    return 'Optionen für $title';
  }

  @override
  String get libraryLinkLabel => 'Link zum Video';

  @override
  String get libraryLinkInvalid => 'Das ist kein gültiger YouTube-Link.';

  @override
  String get libraryTitleLabel => 'Name';

  @override
  String get libraryAddConfirm => 'Hinzufügen';

  @override
  String libraryYouTubeDefaultTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'YouTube-Video vom $dateString';
  }

  @override
  String get libraryUntitled => 'Ohne Titel';

  @override
  String get libraryDeleteTitle => 'Song löschen?';

  @override
  String libraryDeleteBody(String title) {
    return '„$title“ wird mit allen Marken, Loops und Akkorden gelöscht. Die Datei oder das Video selbst bleibt erhalten.';
  }

  @override
  String get librarySharedInvalid =>
      'Der geteilte Text enthält keinen YouTube-Link.';

  @override
  String get librarySharedWaiting =>
      'Der geteilte Link öffnet sich, sobald du hier fertig bist';

  @override
  String get libraryLoadFailed => 'Deine Songs konnten nicht geladen werden.';

  @override
  String get libraryActionFailed =>
      'Das hat nicht geklappt. Bitte versuche es noch einmal.';

  @override
  String get libraryMenu => 'Sammlung';

  @override
  String get libraryImport => 'Songs importieren';

  @override
  String get libraryExport => 'Alle Songs exportieren';

  @override
  String libraryExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs exportiert',
      one: '1 Song exportiert',
    );
    return '$_temp0';
  }

  @override
  String libraryImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs importiert',
      one: '1 Song importiert',
    );
    return '$_temp0';
  }

  @override
  String libraryImportedSome(int added, int skipped) {
    return '$added importiert, $skipped schon da';
  }

  @override
  String get libraryImportUnreadable => 'Das ist keine Loopr-Sammlung.';

  @override
  String get practiceChooseFile => 'Datei neu auswählen';

  @override
  String get librarySearch => 'Name oder Interpret suchen';

  @override
  String get librarySearchBack => 'Suche beenden';

  @override
  String get librarySearchClear => 'Suche leeren';

  @override
  String librarySearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs in allen Ordnern',
      one: '1 Song in allen Ordnern',
      zero: 'Nichts gefunden',
    );
    return '$_temp0';
  }

  @override
  String librarySongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Keine Songs',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Auswählen';

  @override
  String librarySelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get librarySelectEnd => 'Auswahl beenden';

  @override
  String get libraryFolderBack => 'Zurück';

  @override
  String get libraryFolderEmpty => 'Dieser Ordner ist leer';

  @override
  String get libraryFolderEmptyBody =>
      'Tippe auf +, um hier einen Song hinzuzufügen, oder verschiebe Songs hierher.';

  @override
  String get libraryNewFolder => 'Neuer Ordner';

  @override
  String get libraryNewFolderHint => 'Songs sortieren';

  @override
  String get libraryRenameFolderTitle => 'Ordner umbenennen';

  @override
  String get libraryNoFolder => 'ohne Ordner';

  @override
  String get libraryFolderLabel => 'Ordner';

  @override
  String get libraryEdit => 'Bearbeiten';

  @override
  String get libraryEditTitle => 'Song bearbeiten';

  @override
  String get libraryArtistLabel => 'Interpret (optional)';

  @override
  String get libraryNoteLabel => 'Notiz (optional)';

  @override
  String get libraryNoteHint => 'z. B. Kapo 2 oder Drop D';

  @override
  String get libraryClearField => 'Feld leeren';

  @override
  String get libraryTitleLoading => 'Titel wird geladen …';

  @override
  String get libraryTitleSuggested => 'Vorschlag von YouTube, frei änderbar';

  @override
  String libraryAlreadyThere(String title) {
    return 'Dieses Video hast du schon: „$title“';
  }

  @override
  String get libraryOpenExisting => 'Song öffnen';

  @override
  String get libraryMove => 'Verschieben';

  @override
  String get libraryCopy => 'Kopieren';

  @override
  String get libraryWhere => 'Wohin?';

  @override
  String get libraryMoveHint => 'Ein Tipp auf den Ordner verschiebt sofort.';

  @override
  String get libraryCopyHint =>
      'Ein Tipp auf den Ordner kopiert sofort, mit allen Marken, Loops und Akkorden.';

  @override
  String get libraryTargetIsHere => 'liegt schon hier';

  @override
  String get libraryTargetIsChosen => 'ausgewählt';

  @override
  String libraryCopyName(String name) {
    return '$name (Kopie)';
  }

  @override
  String libraryMoved(String folder) {
    return 'In „$folder“ verschoben';
  }

  @override
  String libraryCopied(String folder) {
    return 'In „$folder“ kopiert';
  }

  @override
  String get libraryDeleted => 'Gelöscht';

  @override
  String get libraryUndo => 'Rückgängig';

  @override
  String get libraryDeleteFolderTitle => 'Ordner löschen?';

  @override
  String libraryDeleteFolderBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '„$name“ wird mit $count Songs darin gelöscht. Dateien und Videos selbst bleiben erhalten.',
      one:
          '„$name“ wird mit 1 Song darin gelöscht. Dateien und Videos selbst bleiben erhalten.',
      zero: 'Der leere Ordner „$name“ wird gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String libraryDeleteManyTitle(int count) {
    return '$count Einträge löschen?';
  }

  @override
  String get libraryDeleteManyBody =>
      'Sie werden mit allen Marken, Loops und Akkorden gelöscht, Ordner mitsamt Inhalt. Dateien und Videos selbst bleiben erhalten.';

  @override
  String get practiceBack => 'Zurück zur Bibliothek';

  @override
  String get practiceLoading => 'Wird geladen …';

  @override
  String get practicePlay => 'Abspielen';

  @override
  String get practicePause => 'Pause';

  @override
  String practiceSkipBack(int seconds) {
    return '$seconds Sekunden zurück';
  }

  @override
  String practiceSkipForward(int seconds) {
    return '$seconds Sekunden vor';
  }

  @override
  String practiceSkipBackShort(int seconds) {
    return '−$seconds s';
  }

  @override
  String practiceSkipForwardShort(int seconds) {
    return '+$seconds s';
  }

  @override
  String get practiceSpeed => 'Tempo';

  @override
  String practiceSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String get practiceSpeedSlower => 'Etwas langsamer';

  @override
  String get practiceSpeedFaster => 'Etwas schneller';

  @override
  String get practiceSpeedReset => 'Zurück auf 1×';

  @override
  String get practiceInputOpen =>
      'Erst den Namen speichern oder das Fenster schließen';

  @override
  String practiceLoopRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String get practiceLoopNameTitle => 'Loop benennen';

  @override
  String practiceLoopStart(String time) {
    return 'A $time';
  }

  @override
  String practiceLoopEnd(String time) {
    return 'B $time';
  }

  @override
  String practiceLoopStartEarlier(int milliseconds) {
    return 'A $milliseconds ms früher';
  }

  @override
  String practiceLoopStartLater(int milliseconds) {
    return 'A $milliseconds ms später';
  }

  @override
  String practiceLoopEndEarlier(int milliseconds) {
    return 'B $milliseconds ms früher';
  }

  @override
  String practiceLoopEndLater(int milliseconds) {
    return 'B $milliseconds ms später';
  }

  @override
  String get practiceLoopDeleted => 'Loop gelöscht';

  @override
  String get practiceMarker => 'Marke';

  @override
  String practiceMarkerAt(String time) {
    return 'Marke bei $time';
  }

  @override
  String practiceMarkerAdded(String time) {
    return 'Marke bei $time gesetzt';
  }

  @override
  String practiceMarkerNumbered(int number, String time) {
    return '$number · $time';
  }

  @override
  String get practiceMarkerName => 'Benennen';

  @override
  String get practiceMarkerNameTitle => 'Marke benennen';

  @override
  String get practiceMarkerDeleted => 'Marke gelöscht';

  @override
  String get practiceName => 'Name (optional)';

  @override
  String get practiceChord => 'Akkord';

  @override
  String practiceChordAt(String chord, String time) {
    return '$chord bei $time';
  }

  @override
  String get practiceChordEdit => 'Akkord ändern';

  @override
  String get practiceChordEditing => 'Du änderst';

  @override
  String practiceChordBefore(String chord, String time) {
    return 'vorher $chord, $time';
  }

  @override
  String get practiceChordName => 'Name';

  @override
  String get practiceChordTime => 'Zeitpunkt';

  @override
  String get practiceChordDone => 'Fertig';

  @override
  String get practiceChordPrevious => 'Voriger Akkord';

  @override
  String get practiceChordNext => 'Nächster Akkord';

  @override
  String get practiceChordPassage => 'Akkord hören';

  @override
  String get practiceChordOnset => 'Einsatz hören';

  @override
  String get practiceChordPassageStop => 'Anhalten';

  @override
  String get practiceChordEarlier => 'früher';

  @override
  String get practiceChordLater => 'später';

  @override
  String get practiceChordStepLargeBack => '−0,5 s';

  @override
  String get practiceChordStepBack => '−0,1 s';

  @override
  String get practiceChordStep => '+0,1 s';

  @override
  String get practiceChordStepLarge => '+0,5 s';

  @override
  String practiceChordLens(String chord, String time) {
    return 'Akkord $chord bei $time, zum Verschieben ziehen';
  }

  @override
  String practiceChordDeleted(String chord) {
    return '$chord gelöscht';
  }

  @override
  String get practiceUndo => 'Rückgängig';

  @override
  String get practiceSaveFailed =>
      'Die Änderung konnte nicht gespeichert werden.';

  @override
  String get practiceLoadFailed =>
      'Marken, Loops und Akkorde konnten nicht geladen werden.';

  @override
  String practiceTime(int minutes, String seconds) {
    return '$minutes:$seconds';
  }

  @override
  String get practiceRetry => 'Erneut versuchen';

  @override
  String get practiceErrorFileNotFound =>
      'Die Datei wurde nicht gefunden. Vielleicht wurde sie verschoben oder gelöscht.';

  @override
  String get practiceErrorVideoNotFound =>
      'Das Video wurde nicht gefunden. Vielleicht wurde es gelöscht oder ist privat.';

  @override
  String get practiceErrorAccessLost =>
      'Loopr darf die Datei nicht mehr öffnen. Füge sie in der Bibliothek erneut hinzu.';

  @override
  String get practiceErrorEmbeddingBlocked =>
      'Dieses Video ist nicht verfügbar oder darf nur auf YouTube selbst abgespielt werden. Wähle ein anderes Video.';

  @override
  String get practiceErrorOffline =>
      'Keine Internetverbindung. YouTube-Videos brauchen Internet.';

  @override
  String get practiceErrorUnknown => 'Die Wiedergabe ist fehlgeschlagen.';

  @override
  String get timelineWholeSong => 'Ganzer Song';

  @override
  String get timelineReturnToPlayhead => 'Zum Cursor';

  @override
  String get timelineZoomIn => 'Vergrößern';

  @override
  String timelineTotalDuration(String duration) {
    return ' / $duration';
  }

  @override
  String get timelinePositionLabel => 'Position im Song';

  @override
  String timelinePositionValue(String position, String duration) {
    return '$position von $duration';
  }

  @override
  String timelineTimePrecise(String time, String fraction) {
    return '$time,$fraction';
  }

  @override
  String get timelineEmptyHint => 'Hier erscheinen deine Akkorde';

  @override
  String get timelineNotReady =>
      'Die Zeitleiste erscheint, sobald der Song geladen ist.';

  @override
  String get timelineLoopStartLabel => 'Loop-Anfang';

  @override
  String get timelineLoopEndLabel => 'Loop-Ende';

  @override
  String timelineBoundLoopEdgeLabel(String edge) {
    return '$edge, mit Marke verbunden';
  }

  @override
  String timelinePendingLoopLabel(String time) {
    return 'Loop-Anfang bei $time, Ende fehlt noch';
  }

  @override
  String timelineMarkerLabel(String name, String time) {
    return 'Marke $name bei $time';
  }

  @override
  String timelineMarkerUnnamedLabel(String time) {
    return 'Marke bei $time';
  }

  @override
  String timelineChordLabel(String chord, String time) {
    return 'Akkord $chord bei $time';
  }

  @override
  String get timelineNoChords => 'Noch keine Akkorde';

  @override
  String get timelineNoCurrentChord => '–';

  @override
  String get timelineNoCurrentChordLabel => 'Gerade kein Akkord';

  @override
  String timelineCurrentChordLabel(String chord) {
    return 'Akkord $chord';
  }

  @override
  String get timelineNextChord => 'Danach';

  @override
  String timelineNextChordLabel(String chord) {
    return 'Danach $chord';
  }

  @override
  String get timelineSharps => '#';

  @override
  String get timelineFlats => 'b';

  @override
  String get timelineSharpsLabel => 'Kreuz, einen Halbton höher';

  @override
  String get timelineFlatsLabel => 'B, einen Halbton tiefer';

  @override
  String timelineChordQuality(String quality) {
    String _temp0 = intl.Intl.selectLogic(quality, {
      'major': 'Dur',
      'minor': 'Moll',
      'dominant7': 'Septakkord',
      'major7': 'Großer Septakkord',
      'minor7': 'Moll-Septakkord',
      'sus2': 'Sus 2',
      'sus4': 'Sus 4',
      'diminished': 'Vermindert',
      'augmented': 'Übermäßig',
      'power': 'Powerchord',
      'other': 'Akkord',
    });
    return '$_temp0';
  }

  @override
  String get timelineChordApply => 'Übernehmen';

  @override
  String get practiceReturnTo => 'Zurück zu';

  @override
  String practiceReturnToMarker(String marker) {
    return 'Zurück zu $marker';
  }

  @override
  String get practiceSongStart => 'Anfang';

  @override
  String get practiceMarkerMenu => 'Marke auswählen';

  @override
  String get practiceMarkersEmpty =>
      'Tippe beim Hören auf „Marke“, um eine Stelle zu merken.';

  @override
  String get practiceEdit => 'Bearbeiten';

  @override
  String practiceEditItem(String item) {
    return '$item bearbeiten';
  }

  @override
  String get practiceLoopMenu => 'Loop auswählen';

  @override
  String get practiceLoop => 'Loop';

  @override
  String get practiceLoopOn => 'Loop an';

  @override
  String get practiceLoopIsOff => 'Loop aus';

  @override
  String get practiceLoopTooShort => 'Loop zu kurz';

  @override
  String get practiceLoopTooShortNotice =>
      'Der Loop ist zu kurz und wurde ausgeschaltet.';

  @override
  String get practiceLoopSetA => 'A setzen';

  @override
  String get practiceLoopSetB => 'B setzen';

  @override
  String practiceLoopStartAt(String time) {
    return 'A bei $time';
  }

  @override
  String get practiceLoopCancel => 'Loop abbrechen';

  @override
  String get practiceLoopNewHere => 'Neuer Loop ab hier';

  @override
  String get practiceLoopNewFromMarkers => 'Neuer Loop aus zwei Marken';

  @override
  String get practiceLoopFirstMarker => 'Anfang: Marke wählen';

  @override
  String get practiceLoopSecondMarker => 'Ende: Marke wählen';

  @override
  String get practiceLoopEdgeFree => 'Freier Punkt';

  @override
  String get practiceLoopStartReference => 'Anfang A festlegen';

  @override
  String get practiceLoopEndReference => 'Ende B festlegen';

  @override
  String get practiceKey => 'Tonart';

  @override
  String get practiceKeyHint => 'Nur die Namen ändern sich, nicht der Klang';

  @override
  String get practiceKeyQuestion => 'Wie hast du mitgeschrieben?';

  @override
  String get practiceKeyQuestionHint =>
      'Danach stellst du die andere Tonart ein';

  @override
  String get practiceKeyWroteOriginal => 'Im Original';

  @override
  String get practiceKeyWroteMine => 'In meiner Tonart';

  @override
  String get practiceKeyChangeWritten => 'Ändern, wie du mitgeschrieben hast';

  @override
  String get practiceKeyPickTone => 'Ton direkt wählen';

  @override
  String practiceKeyToneTitle(String chord) {
    return 'Aus $chord wird …';
  }

  @override
  String get practiceKeyLower => 'Einen Halbton tiefer';

  @override
  String get practiceKeyHigher => 'Einen Halbton höher';

  @override
  String get practiceKeySame => 'Noch gleich';

  @override
  String practiceKeySemitones(String signed, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Halbtöne',
      one: 'Halbton',
    );
    return '$signed $_temp0';
  }

  @override
  String get practiceKeyDone => 'Fertig';

  @override
  String get practiceVersionOriginal => 'Original';

  @override
  String get practiceVersionMine => 'Ich spiele';
}
