# Bibliothek mit Ordnern

Richtung des Users: „Für die einzelnen gespeicherten Einträge braucht es mal noch mehr Felder. Es soll eine Art Ordnerhierarchie geben. Man soll die dementsprechend verschieben, kopieren, löschen, einfügen, umbenennen können. Nach Interpret und so soll man auch suchen können (optionales Feld). Bei YouTube-Eingaben soll der Titel direkt als Vorschlag ins Name-Textfeld übernommen werden (kann aber verändert werden).“

Bildschirm: Startseite „Meine Songs“ und das Hinzufügen. Aktuelles Aussehen: `design/reference/library.png`. Stil, Farben und Knöpfe wie `design/reference/control-bar.png`.

Muss können:
- Ordner in Ordnern, Songs auch ohne Ordner. Neuer Ordner.
- Songs und Ordner: umbenennen, verschieben, kopieren, einfügen, löschen; auch mehrere auf einmal
- Felder je Song: Name (Pflicht), Interpret (optional), Ordner. Höchstens ein weiteres optionales Feld, wenn es beim Üben wirklich hilft.
- Suche über Name und Interpret in allen Ordnern; Treffer zeigen, in welchem Ordner sie liegen
- Hinzufügen: Datei vom Handy oder YouTube-Link. Beim Link steht der Videotitel schon als Vorschlag im Namensfeld und ist änderbar.

Wichtig: Die App bleibt extrem einfach. Wer nur fünf Songs ohne Ordner hat, darf von alldem nichts Störendes merken. Song öffnen ist immer ein Tipp. Plus-Knopf normal groß (56 px), nie größer.

Zustände, hier ausnahmsweise 4: 1. `01-ordner`: geöffneter Unterordner mit Ordnern und Songs. 2. `02-verschieben`: zwei Songs werden gerade in einen anderen Ordner verschoben oder kopiert. 3. `03-suche`: Suche nach „oasis“ mit Treffern aus mehreren Ordnern. 4. `04-youtube`: Link eingefügt, Titel vorgeschlagen, Interpret und Ordner sichtbar.

Aufgaben für Tester:
1. Verschiebe zwei Songs in den Ordner „Fingerpicking“.
2. Finde alle Songs von Oasis und öffne einen.
3. Füge ein YouTube-Video hinzu, kürze den Namen und trag den Interpreten ein.
