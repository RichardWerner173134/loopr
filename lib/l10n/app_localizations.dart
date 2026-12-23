import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de')];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Loopr'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get commonSave;

  /// No description provided for @commonRename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get commonRename;

  /// No description provided for @libraryTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Songs'**
  String get libraryTitle;

  /// No description provided for @libraryAdd.
  ///
  /// In de, this message translates to:
  /// **'Song hinzufügen'**
  String get libraryAdd;

  /// No description provided for @libraryAddFile.
  ///
  /// In de, this message translates to:
  /// **'Datei'**
  String get libraryAddFile;

  /// No description provided for @libraryAddFileHint.
  ///
  /// In de, this message translates to:
  /// **'Audio oder Video von diesem Gerät'**
  String get libraryAddFileHint;

  /// No description provided for @libraryAddYouTube.
  ///
  /// In de, this message translates to:
  /// **'YouTube-Link'**
  String get libraryAddYouTube;

  /// No description provided for @libraryAddYouTubeHint.
  ///
  /// In de, this message translates to:
  /// **'Video zum Üben, braucht Internet'**
  String get libraryAddYouTubeHint;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Songs'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf +, um eine Datei oder ein YouTube-Video hinzuzufügen.'**
  String get libraryEmptyBody;

  /// No description provided for @librarySourceAudio.
  ///
  /// In de, this message translates to:
  /// **'Audiodatei'**
  String get librarySourceAudio;

  /// No description provided for @librarySourceVideo.
  ///
  /// In de, this message translates to:
  /// **'Videodatei'**
  String get librarySourceVideo;

  /// No description provided for @librarySourceYouTube.
  ///
  /// In de, this message translates to:
  /// **'YouTube'**
  String get librarySourceYouTube;

  /// No description provided for @librarySongMenu.
  ///
  /// In de, this message translates to:
  /// **'Optionen für {title}'**
  String librarySongMenu(String title);

  /// No description provided for @libraryLinkLabel.
  ///
  /// In de, this message translates to:
  /// **'Link zum Video'**
  String get libraryLinkLabel;

  /// No description provided for @libraryLinkInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein gültiger YouTube-Link.'**
  String get libraryLinkInvalid;

  /// No description provided for @libraryTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get libraryTitleLabel;

  /// No description provided for @libraryTitleOptionalLabel.
  ///
  /// In de, this message translates to:
  /// **'Titel (optional)'**
  String get libraryTitleOptionalLabel;

  /// No description provided for @libraryAddConfirm.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get libraryAddConfirm;

  /// No description provided for @libraryYouTubeDefaultTitle.
  ///
  /// In de, this message translates to:
  /// **'YouTube-Video vom {date}'**
  String libraryYouTubeDefaultTitle(DateTime date);

  /// No description provided for @libraryUntitled.
  ///
  /// In de, this message translates to:
  /// **'Ohne Titel'**
  String get libraryUntitled;

  /// No description provided for @libraryRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Song umbenennen'**
  String get libraryRenameTitle;

  /// No description provided for @libraryDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Song löschen?'**
  String get libraryDeleteTitle;

  /// No description provided for @libraryDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ wird mit allen Marken, Loops und Akkorden gelöscht. Die Datei oder das Video selbst bleibt erhalten.'**
  String libraryDeleteBody(String title);

  /// No description provided for @librarySharedInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der geteilte Text enthält keinen YouTube-Link.'**
  String get librarySharedInvalid;

  /// No description provided for @libraryLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Deine Songs konnten nicht geladen werden.'**
  String get libraryLoadFailed;

  /// No description provided for @libraryActionFailed.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt. Bitte versuche es noch einmal.'**
  String get libraryActionFailed;

  /// No description provided for @practiceBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Bibliothek'**
  String get practiceBack;

  /// No description provided for @practiceLoading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get practiceLoading;

  /// No description provided for @practicePlay.
  ///
  /// In de, this message translates to:
  /// **'Abspielen'**
  String get practicePlay;

  /// No description provided for @practicePause.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get practicePause;

  /// No description provided for @practiceSkipBack.
  ///
  /// In de, this message translates to:
  /// **'{seconds} Sekunden zurück'**
  String practiceSkipBack(int seconds);

  /// No description provided for @practiceSkipForward.
  ///
  /// In de, this message translates to:
  /// **'{seconds} Sekunden vor'**
  String practiceSkipForward(int seconds);

  /// No description provided for @practiceSpeed.
  ///
  /// In de, this message translates to:
  /// **'Tempo'**
  String get practiceSpeed;

  /// No description provided for @practiceSpeedValue.
  ///
  /// In de, this message translates to:
  /// **'{speed}×'**
  String practiceSpeedValue(double speed);

  /// No description provided for @practiceLoopSetStart.
  ///
  /// In de, this message translates to:
  /// **'Loop A'**
  String get practiceLoopSetStart;

  /// No description provided for @practiceLoopSetEnd.
  ///
  /// In de, this message translates to:
  /// **'Loop B'**
  String get practiceLoopSetEnd;

  /// No description provided for @practiceLoopOff.
  ///
  /// In de, this message translates to:
  /// **'Loop aus'**
  String get practiceLoopOff;

  /// No description provided for @practiceLoopHint.
  ///
  /// In de, this message translates to:
  /// **'Loop: am Anfang A tippen, am Ende B.'**
  String get practiceLoopHint;

  /// No description provided for @practiceLoopStartSet.
  ///
  /// In de, this message translates to:
  /// **'A bei {time}. Tippe am Ende auf B.'**
  String practiceLoopStartSet(String time);

  /// No description provided for @practiceLoopRange.
  ///
  /// In de, this message translates to:
  /// **'{start} – {end}'**
  String practiceLoopRange(String start, String end);

  /// No description provided for @practiceLoopEdit.
  ///
  /// In de, this message translates to:
  /// **'Loop bearbeiten'**
  String get practiceLoopEdit;

  /// No description provided for @practiceLoopNameTitle.
  ///
  /// In de, this message translates to:
  /// **'Loop benennen'**
  String get practiceLoopNameTitle;

  /// No description provided for @practiceLoopStart.
  ///
  /// In de, this message translates to:
  /// **'A {time}'**
  String practiceLoopStart(String time);

  /// No description provided for @practiceLoopEnd.
  ///
  /// In de, this message translates to:
  /// **'B {time}'**
  String practiceLoopEnd(String time);

  /// No description provided for @practiceLoopStartEarlier.
  ///
  /// In de, this message translates to:
  /// **'A {milliseconds} ms früher'**
  String practiceLoopStartEarlier(int milliseconds);

  /// No description provided for @practiceLoopStartLater.
  ///
  /// In de, this message translates to:
  /// **'A {milliseconds} ms später'**
  String practiceLoopStartLater(int milliseconds);

  /// No description provided for @practiceLoopEndEarlier.
  ///
  /// In de, this message translates to:
  /// **'B {milliseconds} ms früher'**
  String practiceLoopEndEarlier(int milliseconds);

  /// No description provided for @practiceLoopEndLater.
  ///
  /// In de, this message translates to:
  /// **'B {milliseconds} ms später'**
  String practiceLoopEndLater(int milliseconds);

  /// No description provided for @practiceLoopDeleted.
  ///
  /// In de, this message translates to:
  /// **'Loop gelöscht'**
  String get practiceLoopDeleted;

  /// No description provided for @practiceMarker.
  ///
  /// In de, this message translates to:
  /// **'Marke'**
  String get practiceMarker;

  /// No description provided for @practiceMarkerAt.
  ///
  /// In de, this message translates to:
  /// **'Marke bei {time}'**
  String practiceMarkerAt(String time);

  /// No description provided for @practiceMarkerAdded.
  ///
  /// In de, this message translates to:
  /// **'Marke bei {time} gesetzt'**
  String practiceMarkerAdded(String time);

  /// No description provided for @practiceMarkerName.
  ///
  /// In de, this message translates to:
  /// **'Benennen'**
  String get practiceMarkerName;

  /// No description provided for @practiceMarkerNameTitle.
  ///
  /// In de, this message translates to:
  /// **'Marke benennen'**
  String get practiceMarkerNameTitle;

  /// No description provided for @practiceMarkerDeleted.
  ///
  /// In de, this message translates to:
  /// **'Marke gelöscht'**
  String get practiceMarkerDeleted;

  /// No description provided for @practiceName.
  ///
  /// In de, this message translates to:
  /// **'Name (optional)'**
  String get practiceName;

  /// No description provided for @practiceChord.
  ///
  /// In de, this message translates to:
  /// **'Akkord'**
  String get practiceChord;

  /// No description provided for @practiceChordAt.
  ///
  /// In de, this message translates to:
  /// **'{chord} bei {time}'**
  String practiceChordAt(String chord, String time);

  /// No description provided for @practiceChordEdit.
  ///
  /// In de, this message translates to:
  /// **'Akkord ändern'**
  String get practiceChordEdit;

  /// No description provided for @practiceChordDeleted.
  ///
  /// In de, this message translates to:
  /// **'{chord} gelöscht'**
  String practiceChordDeleted(String chord);

  /// No description provided for @practiceUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get practiceUndo;

  /// No description provided for @practiceSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Änderung konnte nicht gespeichert werden.'**
  String get practiceSaveFailed;

  /// No description provided for @practiceLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Marken, Loops und Akkorde konnten nicht geladen werden.'**
  String get practiceLoadFailed;

  /// No description provided for @practiceTime.
  ///
  /// In de, this message translates to:
  /// **'{minutes}:{seconds}'**
  String practiceTime(int minutes, String seconds);

  /// No description provided for @practiceRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get practiceRetry;

  /// No description provided for @practiceErrorFileNotFound.
  ///
  /// In de, this message translates to:
  /// **'Die Datei wurde nicht gefunden. Vielleicht wurde sie verschoben oder gelöscht.'**
  String get practiceErrorFileNotFound;

  /// No description provided for @practiceErrorVideoNotFound.
  ///
  /// In de, this message translates to:
  /// **'Das Video wurde nicht gefunden. Vielleicht wurde es gelöscht oder ist privat.'**
  String get practiceErrorVideoNotFound;

  /// No description provided for @practiceErrorAccessLost.
  ///
  /// In de, this message translates to:
  /// **'Loopr darf die Datei nicht mehr öffnen. Füge sie in der Bibliothek erneut hinzu.'**
  String get practiceErrorAccessLost;

  /// No description provided for @practiceErrorEmbeddingBlocked.
  ///
  /// In de, this message translates to:
  /// **'Dieses Video ist nicht verfügbar oder darf nur auf YouTube selbst abgespielt werden. Wähle ein anderes Video.'**
  String get practiceErrorEmbeddingBlocked;

  /// No description provided for @practiceErrorOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Internetverbindung. YouTube-Videos brauchen Internet.'**
  String get practiceErrorOffline;

  /// No description provided for @practiceErrorUnknown.
  ///
  /// In de, this message translates to:
  /// **'Die Wiedergabe ist fehlgeschlagen.'**
  String get practiceErrorUnknown;

  /// No description provided for @timelineWholeSong.
  ///
  /// In de, this message translates to:
  /// **'Ganzer Song'**
  String get timelineWholeSong;

  /// No description provided for @timelineReturnToPlayhead.
  ///
  /// In de, this message translates to:
  /// **'Zum Cursor'**
  String get timelineReturnToPlayhead;

  /// No description provided for @timelineZoomIn.
  ///
  /// In de, this message translates to:
  /// **'Vergrößern'**
  String get timelineZoomIn;

  /// No description provided for @timelinePosition.
  ///
  /// In de, this message translates to:
  /// **'{position} / {duration}'**
  String timelinePosition(String position, String duration);

  /// No description provided for @timelinePositionLabel.
  ///
  /// In de, this message translates to:
  /// **'Position im Song'**
  String get timelinePositionLabel;

  /// No description provided for @timelinePositionValue.
  ///
  /// In de, this message translates to:
  /// **'{position} von {duration}'**
  String timelinePositionValue(String position, String duration);

  /// No description provided for @timelineTimePrecise.
  ///
  /// In de, this message translates to:
  /// **'{time},{fraction}'**
  String timelineTimePrecise(String time, String fraction);

  /// No description provided for @timelineNotReady.
  ///
  /// In de, this message translates to:
  /// **'Die Zeitleiste erscheint, sobald der Song geladen ist.'**
  String get timelineNotReady;

  /// No description provided for @timelineLoopStart.
  ///
  /// In de, this message translates to:
  /// **'A'**
  String get timelineLoopStart;

  /// No description provided for @timelineLoopEnd.
  ///
  /// In de, this message translates to:
  /// **'B'**
  String get timelineLoopEnd;

  /// No description provided for @timelineLoopStartLabel.
  ///
  /// In de, this message translates to:
  /// **'Loop-Anfang'**
  String get timelineLoopStartLabel;

  /// No description provided for @timelineLoopEndLabel.
  ///
  /// In de, this message translates to:
  /// **'Loop-Ende'**
  String get timelineLoopEndLabel;

  /// No description provided for @timelinePendingLoopLabel.
  ///
  /// In de, this message translates to:
  /// **'Loop-Anfang bei {time}, Ende fehlt noch'**
  String timelinePendingLoopLabel(String time);

  /// No description provided for @timelineMarkerLabel.
  ///
  /// In de, this message translates to:
  /// **'Marke {name} bei {time}'**
  String timelineMarkerLabel(String name, String time);

  /// No description provided for @timelineMarkerUnnamedLabel.
  ///
  /// In de, this message translates to:
  /// **'Marke bei {time}'**
  String timelineMarkerUnnamedLabel(String time);

  /// No description provided for @timelineChordLabel.
  ///
  /// In de, this message translates to:
  /// **'Akkord {chord} bei {time}'**
  String timelineChordLabel(String chord, String time);

  /// No description provided for @timelineNoChords.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Akkorde'**
  String get timelineNoChords;

  /// No description provided for @timelineNoCurrentChord.
  ///
  /// In de, this message translates to:
  /// **'–'**
  String get timelineNoCurrentChord;

  /// No description provided for @timelineNoCurrentChordLabel.
  ///
  /// In de, this message translates to:
  /// **'Gerade kein Akkord'**
  String get timelineNoCurrentChordLabel;

  /// No description provided for @timelineCurrentChordLabel.
  ///
  /// In de, this message translates to:
  /// **'Akkord {chord}'**
  String timelineCurrentChordLabel(String chord);

  /// No description provided for @timelineNextChord.
  ///
  /// In de, this message translates to:
  /// **'Danach'**
  String get timelineNextChord;

  /// No description provided for @timelineNextChordLabel.
  ///
  /// In de, this message translates to:
  /// **'Danach {chord}'**
  String timelineNextChordLabel(String chord);

  /// No description provided for @timelineChordRoot.
  ///
  /// In de, this message translates to:
  /// **'Grundton'**
  String get timelineChordRoot;

  /// No description provided for @timelineChordType.
  ///
  /// In de, this message translates to:
  /// **'Akkordtyp'**
  String get timelineChordType;

  /// No description provided for @timelineSharps.
  ///
  /// In de, this message translates to:
  /// **'#'**
  String get timelineSharps;

  /// No description provided for @timelineFlats.
  ///
  /// In de, this message translates to:
  /// **'b'**
  String get timelineFlats;

  /// No description provided for @timelineSharpsLabel.
  ///
  /// In de, this message translates to:
  /// **'Schreibweise mit Kreuz'**
  String get timelineSharpsLabel;

  /// No description provided for @timelineFlatsLabel.
  ///
  /// In de, this message translates to:
  /// **'Schreibweise mit B'**
  String get timelineFlatsLabel;

  /// No description provided for @timelineChordQuality.
  ///
  /// In de, this message translates to:
  /// **'{quality, select, major{Dur} minor{Moll} dominant7{Septakkord} major7{Großer Septakkord} minor7{Moll-Septakkord} sus2{Sus 2} sus4{Sus 4} diminished{Vermindert} augmented{Übermäßig} power{Powerchord} other{Akkord}}'**
  String timelineChordQuality(String quality);

  /// No description provided for @timelineChordApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get timelineChordApply;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
