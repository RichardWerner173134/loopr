# Entscheidung Transponieren, Runde 2

Status: abgeschlossen. Der User hat Runde 2, run-1 gewählt, gebaut am 2026-12-24.

**Empfehlung: run-1, „Schalter plus Plus und Minus“ (6,6).**
Man sieht immer, welche Fassung gilt, und wechselt mit einem Tipp. Das Einstellblatt ist niedrig und hat nur einen Wert. run-2 (5,4) lässt den Übebildschirm unberührt, das Blatt ist aber überladen, und der Wechsel braucht den Umweg über den Kopf.

Vor dem Bau ändern:
1. Beim ersten Öffnen einmal fragen: „Wie hast du mitgeschrieben?“ Im Original oder in deiner Tonart. Später im Blatt änderbar. Danach heißt das Blatt immer gleich, „Tonart“, und die Seiten tauschen nicht mehr.
2. Tipp auf den Zielakkord zwischen − und + öffnet die zwölf Töne zur Direktwahl.

Offen für den User: Entwurf bestätigen; passt die Frage beim ersten Öffnen?

Umsetzung in Flutter: wie in Runde 1. Akkorde bleiben gespeichert, wie sie geschrieben wurden; je Song Verschiebung, geschriebene Fassung und sichtbare Fassung (Datenbank Version 4). Umrechnung nur für die Anzeige, Eingaben in der anderen Fassung werden zurückgerechnet. Mit dem Bearbeiten der Akkorde abstimmen (`design/2026-12-24-akkorde-bearbeiten`).
