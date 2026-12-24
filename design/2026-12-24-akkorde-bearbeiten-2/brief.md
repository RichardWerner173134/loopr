# Akkorde bearbeiten, zwei Varianten auf Basis von Runde 3

User: „die 3 sieht schon sehr gut aus. aber noch nicht perfekt. mach nochmal auf der basis 2 explore runs.“ Basis: `design/2026-12-24-akkorde-bearbeiten/run-3` (HTML und `notes.md`), dort gilt auch der erste `brief.md`.

Bleibt: Seiten „Name“ und „Zeitpunkt“, Tastenordnung, ‹ ›, Schritte 0,1 und 0,5 s, „Stelle hören“ in Schleife, „vorher …“, Knopf „Tonart“ und Schalter unverändert, Farben. Alles in Flutter mit normalen Mitteln baubar.

In beiden beheben:
- „Löschen“ steht allein in einer leeren Zeile, das Feld soll niedriger werden
- oben steht groß der klingende Akkord, während ein anderer bearbeitet wird
- das hochgesetzte D sieht wie ein Fehler aus: dichte Akkorde brauchen eine klarere Lösung
- mit Video bleiben nur anderthalb Timeline-Zeilen, die Lupe ist überladen, ihr Griff klein
- man sieht nicht, wie man einen Akkord ändert, der gerade nicht klingt

Zustände wie bisher: `01-lesen`, `02-akkord-aendern`, `03-zeitpunkt` (mit Video). Notizen höchstens 10 Zeilen.
