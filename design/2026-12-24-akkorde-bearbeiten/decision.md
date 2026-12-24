# Entscheidung Akkorde lesen und bearbeiten

Status: abgelöst durch `2026-12-24-akkorde-bearbeiten-2`.

**Empfehlung: run-3 (6,4).** Ein Feld mit zwei Seiten, „Name“ und „Zeitpunkt“, statt Menü und großem Auswahlblatt. Am zu F#m7 sind drei Tipps, der Zeitpunkt geht in Schritten von 0,1 s, und die Stelle läuft dabei wiederholt. Rückweg („vorher F#m7, 0:41,2“) steht im Feld.
run-1 (6,2) war eine Kachelwand, run-2 (6,0) hatte keinen Rückweg. Die Punkte liegen eng beieinander und beweisen keinen Fortschritt.

Vor dem Bau ändern:
1. „Löschen“ in die Zeile von „Stelle hören“ oder ans Ende der Zeile „vorher“, damit keine leere Zeile bleibt.
2. In der Akkordzeile steht beim Bearbeiten der bearbeitete Akkord, nicht der gerade klingende.
3. Der Stift sitzt nur im klingenden Akkord. Jeden anderen öffnet langes Drücken direkt, ohne Menü.

Offen: drei dichte lange Namen hintereinander (dritte Stufe). In der App prüfen, ob Zoomen dafür reicht.

Umsetzung in Flutter: ersetzt `chord_picker_sheet.dart` und `showEntryActions` für Akkorde. Bearbeitet wird die sichtbare Fassung über `changeChord(..., version:)`, `moveChord` lässt den Namen unberührt. „Stelle hören“ ist ein eigener vorübergehender Loop, der Loop des Users bleibt gespeichert. Feld im `SheetHost`, Timeline über `timelineCover` verkleinern. Dieselbe Tastatur auch für „Akkord“ setzen.
