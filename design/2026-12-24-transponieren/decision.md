# Entscheidung Transponieren

Status: abgeschlossen. Der User hat Runde 2, run-1 gewählt, gebaut am 2026-12-24.

**Empfehlung: run-3, „Zwei Fassungen, ein Schalter“ (6,6), vereinfacht und mit − und + aus run-1.**
Der Schalter „Original | Ich spiele“ passt zu beiden Fällen und sagt beim Üben immer, was man sieht. „Original finden“ fragt nach dem geprüften Akkord, niemand muss Halbtöne zählen. Die Timeline bleibt ruhig, weil immer nur eine Fassung dasteht.

Ändern:
1. Der Schalter wechselt nur die Fassung. Einstellen bekommt einen eigenen Knopf, Stift und Pfeil im Schalter entfallen.
2. Im Schalter die ersten Akkorde statt eines Buchstabens („C G Am“), damit niemand eine Tonart für den aktuellen Akkord hält.
3. Ein Blatt für beide Fälle: Akkord antippen, Ton wählen, dazu − und + zum Durchprobieren.
4. Ohne Transponieren nur ein kleiner Knopf, kein Schalter.

Verworfen: run-2 (5,8) hat denselben Kern, verdeckt aber die Timeline. run-1 (5,2) ist am einfachsten, sagt aber nie, was das Original ist. run-4 (4,0) ist überladen.

Offen für den User: Passt die Vereinfachung? Reichen genau zwei Fassungen je Song (Original und eine eigene)?

Umsetzung in Flutter: Akkorde bleiben gespeichert, wie sie geschrieben wurden. Je Song kommen dazu: Verschiebung in Halbtönen, ob die geschriebene Fassung das Original ist, welche Fassung gerade zu sehen ist (Datenbank Version 4). Umgerechnet wird nur für die Anzeige. In der verschobenen Fassung neu eingetragene Akkorde werden zurückgerechnet. Schreibweise mit # oder b passend zur Zielfassung wählen.
