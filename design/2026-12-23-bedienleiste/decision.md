# Entscheidung Bedienleiste

Status: nicht umgesetzt. Der User möchte eine zweite Runde, siehe `design/2026-12-23-bedienleiste-2`.

**Empfehlung: run-1, „Setzen und Springen als Paar“ (6,6 gegen 5,4).**
Alles liegt unten in Daumennähe und bleibt mit und ohne Video an derselben Stelle. Marke setzen, Zurück zur Marke, Akkord und Loop bilden ein Feld, -5, Play und +5 sitzen in der Ecke. Die Timeline wird nicht verdeckt.

Vor der Umsetzung ändern:
1. „Marke“ sichtbar vom Listenpfeil absetzen, sonst drohen Fehlgriffe.
2. „Loop an“ in hellem Gelb wie in run-2, statt dunklem Oliv.
3. Pfeilfelder mindestens 56 dp breit, -5 und +5 mit eigener Fläche.

Verworfen: run-2, Werkzeugleiste an der Timeline. Die Knöpfe liegen oben außer Reichweite, wandern mit dem Video, und die schwebende Wiedergabe verdeckt Akkorde.

Offen: Der Knopfblock kostet zwei Reihen Höhe. Querformat und 320 dp Breite sind nicht entworfen.

Umsetzung in Flutter: nur `lib/practice/`. Listen öffnen über dem Feld, höchstens ein Popup gleichzeitig. Zeit und Lupe wandern in den Kopf.
