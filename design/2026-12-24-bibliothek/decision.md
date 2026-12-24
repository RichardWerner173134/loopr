# Entscheidung Bibliothek

Status: run-3 vom User gewählt und umgesetzt, mit den vier Änderungen unten.

**Empfehlung: run-3, „Songs zuerst“ (7,4), mit dem Interpreten-Vorschlag aus run-2.**
Suche und Songs stehen im Mittelpunkt, Ordner brauchen wenig Platz. Verschieben und Kopieren gehen über „Wohin?“ in einem Tipp, ohne selbst zum Zielordner zu navigieren. Der Weg zur Mehrfachauswahl ist sichtbar.

Ändern:
1. Interpret aus dem Videotitel als Knopf vorschlagen („+ Oasis“), wie in run-2.
2. Nach Verschieben und Löschen immer „Rückgängig“ zeigen.
3. Aktionen der Auswahl nach unten in Daumennähe, „Auswählen“ größer.
4. In der Suche den Interpreten nur einfärben, nicht hinterlegen.

Verworfen: run-1 (6,8) ist die schlichteste Alternative, dort muss man zum Ziel navigieren und die Auswahl ist versteckt. run-2 (5,2), der Baum ist auf dem Handy unruhig, das Verschieben überladen.

Entschieden: Feld „Notiz“ ja. Kopien nehmen Marken, Loops und Akkorde mit und sind danach unabhängig. Ein Ordner wird nach Rückfrage mit Inhalt gelöscht, „Rückgängig“ holt alles zurück.

Abweichungen in der App: Beschriftungen sitzen im Feldrand, der YouTube-Link lässt sich nur einmal hinzufügen (danach „Song öffnen“).

Umsetzung in Flutter: Datenbank Version 3 mit Ordnern, Interpret und Notiz, bestehende Songs bleiben erhalten. Titel und Kanal liefert YouTube ohne Schlüssel über oEmbed; ohne Netz bleibt das Feld wie bisher.
