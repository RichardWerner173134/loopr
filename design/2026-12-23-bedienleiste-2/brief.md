# Bedienleiste, zweite Runde

Richtung des Users: „Die drei -5, Play/Pause, +5 (DJ-Panel) nur zusammen verschieben, die gehören zusammen. Vielleicht mal probieren, das DJ-Panel unten mittig zu platzieren. Die anderen irgendwie links/rechts und darüber und darunter aufteilen, z. B. Zeile 1: +Marke, DJ-Panel, +Akkord. Zeile 2: Zurück-zu, Loop an/aus. Da kannst du rumspielen.“
Aus Runde 1: Marke und Akkord unten setzen ist gut. „Zurück zu“ und Loop im selben Klotz mit den Knöpfen sind „noch nicht so cool“. Knöpfe oben sind schlecht, alles muss nach unten.

Bildschirm: Übe-Bildschirm. Kopf, Akkord und Timeline kommen aus `design/2026-12-23-timeline/run-3/01-song-mit-loop.html` und sind nicht Thema: HTML übernehmen, alte Knöpfe über der Timeline und unten entfernen. Position „0:53 / 4:00“ steht unter dem Titel, Lupe und Tempo im Kopf.

Funktionen, alle unten:
- DJ-Panel: -5 s, Play/Pause, +5 s, als eine Einheit, unten mittig
- Marke setzen und Akkord setzen: je ein Tipp
- „Zurück zu <Marke>“: Tipp springt; Pfeil öffnet die Markenliste
- Loop: Tipp schaltet an und aus; Pfeil öffnet die Loop-Liste

Aus dem Test der Runde 1: Pfeil und Nachbarknopf deutlich trennen; Loop an ist hellgelb mit dunkler Schrift, aus ist neutral; alle Tippflächen mindestens 56 px; Leiste so niedrig wie möglich, nichts verdeckt die Timeline.

Zustände: 1. `01-wiedergabe`: Tondatei, Loop aus. 2. `02-youtube-loop-an`: YouTube-Video 412 x 232 oben, Akkord kompakt, Loop an, große Zeile und mindestens zwei schmale sichtbar. 3. `03-markenliste`: Markenliste offen mit 4 Marken, Song wie in 1.

Aufgaben für Tester:
1. Du spielst Gitarre und hörst eine wichtige Stelle. Merk sie dir, ohne die Musik anzuhalten.
2. Spring zurück zum „Refrain“ und halte danach an.
3. Schalte den Loop aus und wähle einen anderen.
