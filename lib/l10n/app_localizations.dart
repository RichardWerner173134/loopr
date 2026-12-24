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
  /// **'Name'**
  String get libraryTitleLabel;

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

  /// No description provided for @librarySharedWaiting.
  ///
  /// In de, this message translates to:
  /// **'Der geteilte Link öffnet sich, sobald du hier fertig bist'**
  String get librarySharedWaiting;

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

  /// No description provided for @libraryMenu.
  ///
  /// In de, this message translates to:
  /// **'Sammlung'**
  String get libraryMenu;

  /// No description provided for @libraryImport.
  ///
  /// In de, this message translates to:
  /// **'Songs importieren'**
  String get libraryImport;

  /// No description provided for @libraryExport.
  ///
  /// In de, this message translates to:
  /// **'Alle Songs exportieren'**
  String get libraryExport;

  /// No description provided for @libraryExported.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one{1 Song exportiert} other{{count} Songs exportiert}}'**
  String libraryExported(int count);

  /// No description provided for @libraryImported.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one{1 Song importiert} other{{count} Songs importiert}}'**
  String libraryImported(int count);

  /// No description provided for @libraryImportedSome.
  ///
  /// In de, this message translates to:
  /// **'{added} importiert, {skipped} schon da'**
  String libraryImportedSome(int added, int skipped);

  /// No description provided for @libraryImportUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine Loopr-Sammlung.'**
  String get libraryImportUnreadable;

  /// No description provided for @practiceChooseFile.
  ///
  /// In de, this message translates to:
  /// **'Datei neu auswählen'**
  String get practiceChooseFile;

  /// No description provided for @librarySearch.
  ///
  /// In de, this message translates to:
  /// **'Name oder Interpret suchen'**
  String get librarySearch;

  /// No description provided for @librarySearchBack.
  ///
  /// In de, this message translates to:
  /// **'Suche beenden'**
  String get librarySearchBack;

  /// No description provided for @librarySearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche leeren'**
  String get librarySearchClear;

  /// No description provided for @librarySearchCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Nichts gefunden} one{1 Song in allen Ordnern} other{{count} Songs in allen Ordnern}}'**
  String librarySearchCount(int count);

  /// No description provided for @librarySongCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Songs} one{1 Song} other{{count} Songs}}'**
  String librarySongCount(int count);

  /// No description provided for @librarySelect.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get librarySelect;

  /// No description provided for @librarySelectedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String librarySelectedCount(int count);

  /// No description provided for @librarySelectEnd.
  ///
  /// In de, this message translates to:
  /// **'Auswahl beenden'**
  String get librarySelectEnd;

  /// No description provided for @libraryFolderBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get libraryFolderBack;

  /// No description provided for @libraryFolderEmpty.
  ///
  /// In de, this message translates to:
  /// **'Dieser Ordner ist leer'**
  String get libraryFolderEmpty;

  /// No description provided for @libraryFolderEmptyBody.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf +, um hier einen Song hinzuzufügen, oder verschiebe Songs hierher.'**
  String get libraryFolderEmptyBody;

  /// No description provided for @libraryNewFolder.
  ///
  /// In de, this message translates to:
  /// **'Neuer Ordner'**
  String get libraryNewFolder;

  /// No description provided for @libraryNewFolderHint.
  ///
  /// In de, this message translates to:
  /// **'Songs sortieren'**
  String get libraryNewFolderHint;

  /// No description provided for @libraryRenameFolderTitle.
  ///
  /// In de, this message translates to:
  /// **'Ordner umbenennen'**
  String get libraryRenameFolderTitle;

  /// No description provided for @libraryNoFolder.
  ///
  /// In de, this message translates to:
  /// **'ohne Ordner'**
  String get libraryNoFolder;

  /// No description provided for @libraryFolderLabel.
  ///
  /// In de, this message translates to:
  /// **'Ordner'**
  String get libraryFolderLabel;

  /// No description provided for @libraryEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get libraryEdit;

  /// No description provided for @libraryEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Song bearbeiten'**
  String get libraryEditTitle;

  /// No description provided for @libraryArtistLabel.
  ///
  /// In de, this message translates to:
  /// **'Interpret (optional)'**
  String get libraryArtistLabel;

  /// No description provided for @libraryNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get libraryNoteLabel;

  /// No description provided for @libraryNoteHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Kapo 2 oder Drop D'**
  String get libraryNoteHint;

  /// No description provided for @libraryClearField.
  ///
  /// In de, this message translates to:
  /// **'Feld leeren'**
  String get libraryClearField;

  /// No description provided for @libraryTitleLoading.
  ///
  /// In de, this message translates to:
  /// **'Titel wird geladen …'**
  String get libraryTitleLoading;

  /// No description provided for @libraryTitleSuggested.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag von YouTube, frei änderbar'**
  String get libraryTitleSuggested;

  /// No description provided for @libraryAlreadyThere.
  ///
  /// In de, this message translates to:
  /// **'Dieses Video hast du schon: „{title}“'**
  String libraryAlreadyThere(String title);

  /// No description provided for @libraryOpenExisting.
  ///
  /// In de, this message translates to:
  /// **'Song öffnen'**
  String get libraryOpenExisting;

  /// No description provided for @libraryMove.
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get libraryMove;

  /// No description provided for @libraryCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get libraryCopy;

  /// No description provided for @libraryWhere.
  ///
  /// In de, this message translates to:
  /// **'Wohin?'**
  String get libraryWhere;

  /// No description provided for @libraryMoveHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Tipp auf den Ordner verschiebt sofort.'**
  String get libraryMoveHint;

  /// No description provided for @libraryCopyHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Tipp auf den Ordner kopiert sofort, mit allen Marken, Loops und Akkorden.'**
  String get libraryCopyHint;

  /// No description provided for @libraryTargetIsHere.
  ///
  /// In de, this message translates to:
  /// **'liegt schon hier'**
  String get libraryTargetIsHere;

  /// No description provided for @libraryTargetIsChosen.
  ///
  /// In de, this message translates to:
  /// **'ausgewählt'**
  String get libraryTargetIsChosen;

  /// No description provided for @libraryCopyName.
  ///
  /// In de, this message translates to:
  /// **'{name} (Kopie)'**
  String libraryCopyName(String name);

  /// No description provided for @libraryMoved.
  ///
  /// In de, this message translates to:
  /// **'In „{folder}“ verschoben'**
  String libraryMoved(String folder);

  /// No description provided for @libraryCopied.
  ///
  /// In de, this message translates to:
  /// **'In „{folder}“ kopiert'**
  String libraryCopied(String folder);

  /// No description provided for @libraryDeleted.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht'**
  String get libraryDeleted;

  /// No description provided for @libraryUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get libraryUndo;

  /// No description provided for @libraryDeleteFolderTitle.
  ///
  /// In de, this message translates to:
  /// **'Ordner löschen?'**
  String get libraryDeleteFolderTitle;

  /// No description provided for @libraryDeleteFolderBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Der leere Ordner „{name}“ wird gelöscht.} one{„{name}“ wird mit 1 Song darin gelöscht. Dateien und Videos selbst bleiben erhalten.} other{„{name}“ wird mit {count} Songs darin gelöscht. Dateien und Videos selbst bleiben erhalten.}}'**
  String libraryDeleteFolderBody(String name, int count);

  /// No description provided for @libraryDeleteManyTitle.
  ///
  /// In de, this message translates to:
  /// **'{count} Einträge löschen?'**
  String libraryDeleteManyTitle(int count);

  /// No description provided for @libraryDeleteManyBody.
  ///
  /// In de, this message translates to:
  /// **'Sie werden mit allen Marken, Loops und Akkorden gelöscht, Ordner mitsamt Inhalt. Dateien und Videos selbst bleiben erhalten.'**
  String get libraryDeleteManyBody;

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

  /// No description provided for @practiceSkipBackShort.
  ///
  /// In de, this message translates to:
  /// **'−{seconds} s'**
  String practiceSkipBackShort(int seconds);

  /// No description provided for @practiceSkipForwardShort.
  ///
  /// In de, this message translates to:
  /// **'+{seconds} s'**
  String practiceSkipForwardShort(int seconds);

  /// No description provided for @practiceSpeed.
  ///
  /// In de, this message translates to:
  /// **'Tempo'**
  String get practiceSpeed;

  /// No description provided for @practiceSpeedValue.
  ///
  /// In de, this message translates to:
  /// **'{speed}×'**
  String practiceSpeedValue(String speed);

  /// No description provided for @practiceSpeedSlower.
  ///
  /// In de, this message translates to:
  /// **'Etwas langsamer'**
  String get practiceSpeedSlower;

  /// No description provided for @practiceSpeedFaster.
  ///
  /// In de, this message translates to:
  /// **'Etwas schneller'**
  String get practiceSpeedFaster;

  /// No description provided for @practiceSpeedReset.
  ///
  /// In de, this message translates to:
  /// **'Zurück auf 1×'**
  String get practiceSpeedReset;

  /// No description provided for @practiceInputOpen.
  ///
  /// In de, this message translates to:
  /// **'Erst den Namen speichern oder das Fenster schließen'**
  String get practiceInputOpen;

  /// No description provided for @practiceLoopRange.
  ///
  /// In de, this message translates to:
  /// **'{start}–{end}'**
  String practiceLoopRange(String start, String end);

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

  /// No description provided for @practiceMarkerNumbered.
  ///
  /// In de, this message translates to:
  /// **'{number} · {time}'**
  String practiceMarkerNumbered(int number, String time);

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

  /// No description provided for @practiceChordEditing.
  ///
  /// In de, this message translates to:
  /// **'Du änderst'**
  String get practiceChordEditing;

  /// No description provided for @practiceChordBefore.
  ///
  /// In de, this message translates to:
  /// **'vorher {chord}, {time}'**
  String practiceChordBefore(String chord, String time);

  /// No description provided for @practiceChordName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get practiceChordName;

  /// No description provided for @practiceChordTime.
  ///
  /// In de, this message translates to:
  /// **'Zeitpunkt'**
  String get practiceChordTime;

  /// No description provided for @practiceChordDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get practiceChordDone;

  /// No description provided for @practiceChordPrevious.
  ///
  /// In de, this message translates to:
  /// **'Voriger Akkord'**
  String get practiceChordPrevious;

  /// No description provided for @practiceChordNext.
  ///
  /// In de, this message translates to:
  /// **'Nächster Akkord'**
  String get practiceChordNext;

  /// No description provided for @practiceChordPassage.
  ///
  /// In de, this message translates to:
  /// **'Akkord hören'**
  String get practiceChordPassage;

  /// No description provided for @practiceChordOnset.
  ///
  /// In de, this message translates to:
  /// **'Einsatz hören'**
  String get practiceChordOnset;

  /// No description provided for @practiceChordPassageStop.
  ///
  /// In de, this message translates to:
  /// **'Anhalten'**
  String get practiceChordPassageStop;

  /// No description provided for @practiceChordEarlier.
  ///
  /// In de, this message translates to:
  /// **'früher'**
  String get practiceChordEarlier;

  /// No description provided for @practiceChordLater.
  ///
  /// In de, this message translates to:
  /// **'später'**
  String get practiceChordLater;

  /// No description provided for @practiceChordStepLargeBack.
  ///
  /// In de, this message translates to:
  /// **'−0,5 s'**
  String get practiceChordStepLargeBack;

  /// No description provided for @practiceChordStepBack.
  ///
  /// In de, this message translates to:
  /// **'−0,1 s'**
  String get practiceChordStepBack;

  /// No description provided for @practiceChordStep.
  ///
  /// In de, this message translates to:
  /// **'+0,1 s'**
  String get practiceChordStep;

  /// No description provided for @practiceChordStepLarge.
  ///
  /// In de, this message translates to:
  /// **'+0,5 s'**
  String get practiceChordStepLarge;

  /// No description provided for @practiceChordLens.
  ///
  /// In de, this message translates to:
  /// **'Akkord {chord} bei {time}, zum Verschieben ziehen'**
  String practiceChordLens(String chord, String time);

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

  /// No description provided for @timelineTotalDuration.
  ///
  /// In de, this message translates to:
  /// **' / {duration}'**
  String timelineTotalDuration(String duration);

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

  /// No description provided for @timelineEmptyHint.
  ///
  /// In de, this message translates to:
  /// **'Hier erscheinen deine Akkorde'**
  String get timelineEmptyHint;

  /// No description provided for @timelineNotReady.
  ///
  /// In de, this message translates to:
  /// **'Die Zeitleiste erscheint, sobald der Song geladen ist.'**
  String get timelineNotReady;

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

  /// No description provided for @timelineBoundLoopEdgeLabel.
  ///
  /// In de, this message translates to:
  /// **'{edge}, mit Marke verbunden'**
  String timelineBoundLoopEdgeLabel(String edge);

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
  /// **'Kreuz, einen Halbton höher'**
  String get timelineSharpsLabel;

  /// No description provided for @timelineFlatsLabel.
  ///
  /// In de, this message translates to:
  /// **'B, einen Halbton tiefer'**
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

  /// No description provided for @practiceReturnTo.
  ///
  /// In de, this message translates to:
  /// **'Zurück zu'**
  String get practiceReturnTo;

  /// No description provided for @practiceReturnToMarker.
  ///
  /// In de, this message translates to:
  /// **'Zurück zu {marker}'**
  String practiceReturnToMarker(String marker);

  /// No description provided for @practiceSongStart.
  ///
  /// In de, this message translates to:
  /// **'Anfang'**
  String get practiceSongStart;

  /// No description provided for @practiceMarkerMenu.
  ///
  /// In de, this message translates to:
  /// **'Marke auswählen'**
  String get practiceMarkerMenu;

  /// No description provided for @practiceMarkersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Tippe beim Hören auf „Marke“, um eine Stelle zu merken.'**
  String get practiceMarkersEmpty;

  /// No description provided for @practiceEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get practiceEdit;

  /// No description provided for @practiceEditItem.
  ///
  /// In de, this message translates to:
  /// **'{item} bearbeiten'**
  String practiceEditItem(String item);

  /// No description provided for @practiceLoopMenu.
  ///
  /// In de, this message translates to:
  /// **'Loop auswählen'**
  String get practiceLoopMenu;

  /// No description provided for @practiceLoop.
  ///
  /// In de, this message translates to:
  /// **'Loop'**
  String get practiceLoop;

  /// No description provided for @practiceLoopOn.
  ///
  /// In de, this message translates to:
  /// **'Loop an'**
  String get practiceLoopOn;

  /// No description provided for @practiceLoopIsOff.
  ///
  /// In de, this message translates to:
  /// **'Loop aus'**
  String get practiceLoopIsOff;

  /// No description provided for @practiceLoopTooShort.
  ///
  /// In de, this message translates to:
  /// **'Loop zu kurz'**
  String get practiceLoopTooShort;

  /// No description provided for @practiceLoopTooShortNotice.
  ///
  /// In de, this message translates to:
  /// **'Der Loop ist zu kurz und wurde ausgeschaltet.'**
  String get practiceLoopTooShortNotice;

  /// No description provided for @practiceLoopSetA.
  ///
  /// In de, this message translates to:
  /// **'A setzen'**
  String get practiceLoopSetA;

  /// No description provided for @practiceLoopSetB.
  ///
  /// In de, this message translates to:
  /// **'B setzen'**
  String get practiceLoopSetB;

  /// No description provided for @practiceLoopStartAt.
  ///
  /// In de, this message translates to:
  /// **'A bei {time}'**
  String practiceLoopStartAt(String time);

  /// No description provided for @practiceLoopCancel.
  ///
  /// In de, this message translates to:
  /// **'Loop abbrechen'**
  String get practiceLoopCancel;

  /// No description provided for @practiceLoopNewHere.
  ///
  /// In de, this message translates to:
  /// **'Neuer Loop ab hier'**
  String get practiceLoopNewHere;

  /// No description provided for @practiceLoopNewFromMarkers.
  ///
  /// In de, this message translates to:
  /// **'Neuer Loop aus zwei Marken'**
  String get practiceLoopNewFromMarkers;

  /// No description provided for @practiceLoopFirstMarker.
  ///
  /// In de, this message translates to:
  /// **'Anfang: Marke wählen'**
  String get practiceLoopFirstMarker;

  /// No description provided for @practiceLoopSecondMarker.
  ///
  /// In de, this message translates to:
  /// **'Ende: Marke wählen'**
  String get practiceLoopSecondMarker;

  /// No description provided for @practiceLoopEdgeFree.
  ///
  /// In de, this message translates to:
  /// **'Freier Punkt'**
  String get practiceLoopEdgeFree;

  /// No description provided for @practiceLoopStartReference.
  ///
  /// In de, this message translates to:
  /// **'Anfang A festlegen'**
  String get practiceLoopStartReference;

  /// No description provided for @practiceLoopEndReference.
  ///
  /// In de, this message translates to:
  /// **'Ende B festlegen'**
  String get practiceLoopEndReference;

  /// No description provided for @practiceKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get practiceKey;

  /// No description provided for @practiceKeyHint.
  ///
  /// In de, this message translates to:
  /// **'Nur die Namen ändern sich, nicht der Klang'**
  String get practiceKeyHint;

  /// No description provided for @practiceKeyQuestion.
  ///
  /// In de, this message translates to:
  /// **'Wie hast du mitgeschrieben?'**
  String get practiceKeyQuestion;

  /// No description provided for @practiceKeyQuestionHint.
  ///
  /// In de, this message translates to:
  /// **'Danach stellst du die andere Tonart ein'**
  String get practiceKeyQuestionHint;

  /// No description provided for @practiceKeyWroteOriginal.
  ///
  /// In de, this message translates to:
  /// **'Im Original'**
  String get practiceKeyWroteOriginal;

  /// No description provided for @practiceKeyWroteMine.
  ///
  /// In de, this message translates to:
  /// **'In meiner Tonart'**
  String get practiceKeyWroteMine;

  /// No description provided for @practiceKeyChangeWritten.
  ///
  /// In de, this message translates to:
  /// **'Ändern, wie du mitgeschrieben hast'**
  String get practiceKeyChangeWritten;

  /// No description provided for @practiceKeyPickTone.
  ///
  /// In de, this message translates to:
  /// **'Ton direkt wählen'**
  String get practiceKeyPickTone;

  /// No description provided for @practiceKeyToneTitle.
  ///
  /// In de, this message translates to:
  /// **'Aus {chord} wird …'**
  String practiceKeyToneTitle(String chord);

  /// No description provided for @practiceKeyLower.
  ///
  /// In de, this message translates to:
  /// **'Einen Halbton tiefer'**
  String get practiceKeyLower;

  /// No description provided for @practiceKeyHigher.
  ///
  /// In de, this message translates to:
  /// **'Einen Halbton höher'**
  String get practiceKeyHigher;

  /// No description provided for @practiceKeySame.
  ///
  /// In de, this message translates to:
  /// **'Noch gleich'**
  String get practiceKeySame;

  /// No description provided for @practiceKeySemitones.
  ///
  /// In de, this message translates to:
  /// **'{signed} {count, plural, =1{Halbton} other{Halbtöne}}'**
  String practiceKeySemitones(String signed, int count);

  /// No description provided for @practiceKeyDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get practiceKeyDone;

  /// No description provided for @practiceVersionOriginal.
  ///
  /// In de, this message translates to:
  /// **'Original'**
  String get practiceVersionOriginal;

  /// No description provided for @practiceVersionMine.
  ///
  /// In de, this message translates to:
  /// **'Ich spiele'**
  String get practiceVersionMine;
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
