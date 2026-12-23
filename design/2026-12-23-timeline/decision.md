# Entscheidung Timeline

Status: noch in der Design-Phase, nicht umgesetzt. Der User möchte die Mischform (run-3 mit der Ruhe von run-1) behalten, auch mit YouTube-Video.

**Empfehlung: run-3, „Fokuszeile“ (7,2).** run-2 „Ein Band“ liegt mit 7,0 praktisch gleichauf, run-1 „Eine feine Linie“ mit 4,6 klar dahinter.
Die spielende Zeile ist groß und zeigt alles, der Rest des Songs bleibt als ruhiger Überblick sichtbar. Jede Zeile hat nur noch eine Spur, die leere zweite ist weg. Der neue, leere Song wirkt aufgeräumt.

Vor der Umsetzung ändern:
1. Marken in den schmalen Zeilen deutlicher, Tippfläche 48 dp.
2. Griffe in den schmalen Zeilen größer; beim Ziehen wird die Zeile unter dem Finger groß.
3. Dichte Songs: etwas mehr Abstand zwischen den schmalen Zeilen, notfalls scrollen.

Verworfen: run-1, Marken und Griffe sind zu klein. run-2 bleibt die Alternative, falls der Zeilenwechsel von run-3 stört; seine Brauntöne haben keine erkennbare Bedeutung.

Offen: Wie sich der Wechsel der großen Zeile beim Abspielen anfühlt, zeigt kein Standbild. Zuerst in der App ausprobieren.

Umsetzung in Flutter: `lib/timeline/`. Nur eine Zeile ist groß, die Gesamthöhe bleibt gleich. Wechsel kurz animieren, nicht während der User zieht oder scrollt.
