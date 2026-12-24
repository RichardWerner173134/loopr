# Loopr

Übe-Player zum Spielen nach Gehör: lokale Audio- und Videodateien oder YouTube, mit Sprungmarken, Loops und Akkorden.

## Testen

In PowerShell 7, im Projektordner:

```powershell
.\dev.ps1            # Handy, falls angeschlossen, sonst Emulator
.\dev.ps1 phone      # nur Handy
.\dev.ps1 emulator   # nur Emulator
.\dev.ps1 install    # fertige App aufs Handy, läuft danach ohne Kabel
.\dev.ps1 devices    # prüfen, ob das Handy erkannt wird
.\dev.ps1 ui         # App im Emulator automatisch durchklicken (Maestro)
.\dev.ps1 test       # Code-Prüfung und automatische Tests
.\dev.ps1 apk        # nur APK bauen
```

`phone` und `emulator` bauen, installieren und starten die App in einem Schritt. Währenddessen: `r` lädt Änderungen neu, `R` startet neu, `q` beendet.

### Handy einmalig vorbereiten

1. Einstellungen, Telefoninfo: 7-mal auf die Build-Nummer tippen.
2. Entwickleroptionen: USB-Debugging einschalten.
3. Mit einem Datenkabel anschließen, USB-Modus „Dateiübertragung“ wählen.
4. Handy entsperren und die Frage „USB-Debugging zulassen?“ bestätigen.

### Kurz durchklicken

1. Datei hinzufügen, abspielen, Tempo auf 0,5 stellen: Die Tonhöhe bleibt gleich.
2. YouTube-Link hinzufügen, oder aus der YouTube-App teilen.
3. Beim Hören eine Marke setzen, woanders hinspringen, Marke antippen.
4. Loop mit A und B setzen: Er wiederholt sich, die Lücke stört nicht.
5. Zwei Akkorde eintragen: Die Anzeige wechselt an der richtigen Stelle.
6. App ganz schließen und neu öffnen: Alles ist noch da, die Datei spielt.

## Design ausprobieren, ohne App-Code

In Claude Code:

```
/design refine auto Die Akkordauswahl soll schneller gehen
/design explore 5 Die Bibliothek soll schöner aussehen
```

`refine` verbessert einen Entwurf Runde für Runde, `explore` macht mehrere verschiedene Entwürfe gleichzeitig. Die Zahl sind die Läufe, bei `auto` entscheidet Claude. Ergebnisse mit Bildern und Punkten: `design/<Datum-Thema>/overview.html`.

## Aufbau

Bereiche und Schnittstellen: [docs/architecture.md](docs/architecture.md). Installierte Werkzeuge: [docs/tooling.md](docs/tooling.md). Texte: `lib/l10n/app_de.arb`.

## Songs auf ein anderes Gerät bringen

In der Bibliothek oben rechts auf ⋮: „Alle Songs exportieren“ schreibt eine Datei mit Ordnern, Marken, Loops und Akkorden, „Songs importieren“ liest sie ein. Schon vorhandene Songs bleiben unberührt. Audiodateien selbst sind nicht enthalten, sie lassen sich beim Öffnen des Songs neu auswählen.

Zum Ausprobieren: `beispiele/loopr-beispiele.json` mit zehn deutschen Weihnachtsliedern.

Einen Beispielsong aus einem YouTube-Link am PC erzeugen: [tools/akkorde](tools/akkorde/README.md).
