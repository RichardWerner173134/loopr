# Timeline, zweite Runde

Feedback des Users zu Runde 1 (`design/2026-12-23-timeline`):
- run-1, feine Linie: „Sieht schon sauberer aus. Die Darstellung gefällt mir schon ziemlich gut.“ Es fehlte das Bild mit YouTube: „Das soll weiterhin gehen.“
- run-2, Band: „Zu überladen, noch nicht gut.“
- run-3, Fokuszeile: „Der Fokus auf der aktuellen Zeile ist cool. Die Mischform behalten wir!“
Ganz am Anfang: „Immer zwei fette Lines pro Zeile, eine komplett leer. Das sollte sauberer, cleaner.“

Ziel: Fokuszeile wie run-3, aber so ruhig wie run-1. Die spielende Zeile ist groß, alle anderen sind schmal mit feiner Linie. Nur eine Spur pro Zeile, wenige Brauntöne, kein Kachelmuster, keine schweren Rahmen.

Rahmen des Bildschirms: `design/2026-12-23-bedienleiste-3/run-1`, HTML übernehmen und nur die Timeline neu gestalten. Kopf, Akkordanzeige, Video und Bedienleiste bleiben unverändert.

Muss zeigen: Zeiten pro Zeile, Akkorde (gelten bis zum nächsten), Marken mit Namen, aktiven Loop mit zwei ziehbaren Enden auch über den Zeilenwechsel; hängt ein Ende an einer Marke, sieht man das.
Aus dem Test der Runde 1: Marken und Griffe auch in schmalen Zeilen gut sichtbar und mit 48 px Tippfläche; ein Griff darf nicht wie ein Pause-Zeichen aussehen; dichte Songs brauchen Luft, dann lieber scrollen.
Keine Wellenform, keine Takte.

Zustände: 1. `01-song-mit-loop`: Tondatei, 4 Minuten, 10 Akkorde, 4 Marken, Loop über einen Zeilenwechsel, Anfang an der Marke „Refrain“. 2. `02-youtube`: derselbe Song mit Video 412 x 232; große Zeile ganz und mindestens zwei schmale sichtbar. 3. `03-dicht-marke-ziehen`: viele kurze Akkorde, 6 Marken, eine Marke wird in der großen Zeile gezogen.

Aufgaben für Tester:
1. Wo im Song bist du gerade, und welcher Akkord kommt als Nächstes?
2. Von wo bis wo läuft der Loop? Verlängere ihn etwas.
3. Finde die Marke „Solo“ und tippe sie an.
