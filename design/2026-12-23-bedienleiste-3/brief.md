# Bedienleiste, dritte Runde

Richtung des Users: „Nummer 2 gewinnt. So wie in Option 2 ist es layouttechnisch korrekt. Aber die zwei Schaltflächen einfach vom Design nochmal minimal überarbeiten. Zurück zu Refrain und Loop an/aus sind hier gemeint.“

Ausgang: `design/2026-12-23-bedienleiste-2/run-2`, die drei HTML-Dateien liegen schon als Kopie im Zielordner.

Ändern, nur das: das Aussehen der zwei Schaltflächen „Zurück zu Refrain“ und „Loop an/aus“ samt ihrer Pfeile, in der flachen Zeile über dem DJ-Panel.
Nicht ändern: Anordnung, Reihenfolge, Höhe der Leiste, Marke, DJ-Panel, Akkord, Kopf, Akkordanzeige, Timeline, Markenliste, Inhalte. Außerhalb der Zeile bleibt jeder Pixel gleich.

Was an den zwei Schaltflächen noch stört:
- „Zurück zu Refrain“ hat keine Fläche und sieht wie eine Info aus, nicht wie ein Knopf.
- Die beiden sind uneinheitlich: freier Text, runder Knopf, Schalter, und bei Loop an plötzlich eine helle Kachel.
- Ausgeschaltet ist der Loop ein kleines Ziel ohne Rahmen. Die Pfeile wirken klein und lose.

Ziel: minimal, leicht und wie aus einem Guss mit der Leiste, kein zweiter schwerer Klotz. Beide erkennbar als Knopf, beide gleich aufgebaut. Tipp auf die Fläche springt bzw. schaltet, der Pfeil öffnet die Liste, beides sichtbar getrennt. Loop an ist auf einen Blick hell, ohne dass sich Form oder Größe ändert. Tippflächen mindestens 56 px.

Zustände: 1. Loop aus. 2. YouTube-Video, Loop an. 3. Markenliste offen.

Aufgaben für Tester:
1. Spring zurück zum „Refrain“ und halte danach an.
2. Ist der Loop gerade an oder aus? Schalte ihn um.
3. Wähle eine andere Marke und danach einen anderen Loop.
