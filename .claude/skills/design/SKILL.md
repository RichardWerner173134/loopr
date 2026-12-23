---
name: design
description: Entwirft UI-Designs als HTML-Mockups ohne App-Code, lässt sie von frischen UX-Testern bepunkten und wählt aus. "/design refine <läufe|auto> <richtung>" verbessert einen Entwurf Runde für Runde, "/design explore <läufe|auto> <richtung>" macht mehrere verschiedene Entwürfe parallel. Nutzen, wenn nach Design-Entwürfen, Varianten oder UX-Bewertung gefragt wird, bevor implementiert wird.
argument-hint: refine|explore <1|2|3|...|auto> <Richtung>
---

# Design ohne App-Code

Aufruf: `$ARGUMENTS`

Erstes Wort: Modus. Zweites Wort: Läufe, eine Zahl oder `auto`. Rest: Richtung in den Worten des Users.
Fehlen die Läufe, gilt `auto`. Fehlt der Modus, nimm `refine`. Nur ohne Richtung nachfragen.

Du bist der Product Owner. Du entwirfst und bepunktest nicht selbst. Kein Code in `lib/`, kein Build, kein Emulator.

## Vorbereitung

1. Ordner `design/<JJJJ-MM-TT>-<kurzname>/` anlegen.
2. `brief.md` schreiben, höchstens 25 Zeilen: Richtung wörtlich, betroffener Bildschirm, was bleiben muss, zu zeigende Zustände (höchstens 3) und 3 Aufgaben für die Tester, z. B. „Setz einen Loop, während du Gitarre hältst“.
3. Aktuelles Aussehen: passendes Bild aus `design/reference/`. Ist es veraltet oder fehlt es, im Brief vermerken.

## Ein Lauf

1. Agent `designer` mit Pfad zu `brief.md`, Referenzbild und Zielordner.
2. Bilder erzeugen: `node .claude/skills/design/design.mjs shots <zielordner>`. Kurz ansehen; Kaputtes geht einmal an denselben Designer zurück.
3. Agent `ux-tester`, jedes Mal neu gestartet, nie fortgesetzt. Er bekommt nur die Bildpfade und die 3 Aufgaben, nie Begründungen, frühere Punkte oder den Modus.
4. Seine JSON-Antwort unverändert als `rating.json` in den Zielordner legen.

## refine

- Läufe sind Runden nacheinander, Ordner `run-1`, `run-2`, ...
- Zahl: genau so viele Runden. `auto`: aufhören, sobald der Schnitt mindestens 8 ist und keine Kategorie unter 7 liegt, oder eine Runde weniger als 0,5 Punkte bringt. Höchstens 5 Runden.
- Zwischen zwei Runden `feedback.md` in den fertigen Lauf schreiben: höchstens 3 konkrete Änderungen und was bleiben soll. Denselben Designer per SendMessage weiterarbeiten lassen; er beginnt mit einer Kopie des besten bisherigen Laufs.
- Es gewinnt der beste Lauf, nicht der letzte.

## explore

- Läufe sind verschiedene Entwürfe gleichzeitig, Ordner `run-1`, `run-2`, ... `auto`: du wählst 3 bis 5.
- Jeder Designer bekommt eine andere Leitidee, die sich im Aufbau unterscheidet, nicht nur in Farben. Alle in einer Nachricht starten, höchstens 5 zugleich.
- Danach ein einziger `ux-tester` für alle Entwürfe zusammen, denn nur im Vergleich sind Punkte aussagekräftig. Die Entwürfe heißen für ihn nur nach ihrem Ordner. Er liefert eine JSON-Liste, je Entwurf eine `rating.json`.
- `auto`: Ist kein Entwurf bei mindestens 7, eine zweite Welle mit neuen Leitideen starten, höchstens eine.

## Abschluss

1. `node .claude/skills/design/design.mjs overview design/<ordner>` erzeugt `overview.html` mit allen Bildern und Punkten.
2. `decision.md`: Empfehlung, Begründung in 3 Sätzen, verworfene Alternativen, offene Fragen, Hinweise für die Umsetzung in Flutter.
3. Antwort an den User: Tabelle mit Punkten, Empfehlung und Link zu `overview.html`, dazu das Bild des Favoriten nennen. Punkte sind eine Hilfe, kein Beweis.
4. Nichts implementieren und nichts committen, bis der User den Entwurf freigibt.
