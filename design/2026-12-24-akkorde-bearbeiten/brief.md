# Akkorde lesen und bearbeiten

Richtung des Users: „ich bin noch nicht zufrieden mit den notationen der akkorde. man kann sie nur super schwer editieren (sowohl den Akkord als auch den zeitpunkt). man kann das manchmal nicht richtig sehen. pass aber auf, dass du die laufenden änderungen vom transpose-feature nicht ignorierst, die sind noch nicht fix. den teil eher nicht anfassen, sondern nur die akkordanzeige und editierung selber.“

Bildschirm: Übebildschirm, Hochformat, die Akkorde in der mehrzeiligen Timeline und alles, was beim Antippen eines Akkords passiert.

Heute im Code:
- Akkord ändern: lange drücken, Menü, „Akkord ändern“, Auswahlblatt (12 Grundtöne, 10 Typen, #/b), „Übernehmen“. Das Blatt verdeckt die Timeline.
- Zeitpunkt ändern: nur mit dem Finger ziehen, der Finger verdeckt die Stelle, keine feine Einstellung. Akkorde mit weniger als 24 px Abstand lassen sich gar nicht ziehen.
- Ein Tipp auf einen Akkord springt dorthin. Schmale Zeilen: Akkorde 17 px, große Zeile 30 bis 36 px. Dichte Akkorde stoßen aneinander.

Muss bleiben: mehrzeilige Timeline mit großer aktueller Zeile, Marken und Loops, Kopfzeile, Bedienleiste, Farben. Video mindestens 200 x 200 und nichts darüber. Höchstens ein Popup. Alles über der Android-Leiste mit 3 Knöpfen. Tippen auf freie Stellen springt weiter dorthin.

Transponieren ist noch nicht entschieden (`design/2026-12-24-transponieren/run-1` und `run-3`, zweite Runde läuft): nicht entwerfen und nicht verändern. Aber Platz lassen: neben Tempo kann ein Knopf dazukommen, in der Akkordzeile rechts ein Schalter „Original | Ich spiele“. Bearbeitet wird immer die Fassung, die man sieht. In `notes.md` festhalten, was sich berührt.

Zustände: 1. `01-lesen`: spielt, dichte Akkorde (auch zwei im Abstand unter 1 s, dazu F#m7, Bbmaj7), kein Akkord gewählt. 2. `02-akkord-aendern`: der falsche Akkord Am bei 0:41 wird zu F#m7. 3. `03-zeitpunkt`: derselbe Akkord soll eine Spur früher kommen, Nachbar dicht daneben, mit YouTube-Video.

Aufgaben für Tester: 1. (Bild 1) Lies mit dem Instrument in der Hand den jetzigen und die nächsten drei Akkorde und sag, wie du einen falschen korrigierst. 2. (Bild 2) Mach aus dem Am bei 0:41 ein F#m7. 3. (Bild 3) Der Akkord kommt eine Spur zu spät. Zieh ihn etwas vor, ohne den Nachbarn zu verschieben, und prüfe es am Klang.
