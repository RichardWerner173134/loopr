# Zurück zum Cursor

Richtung des Users: „ich brauche wieder eine möglichkeit dafür, nach dem reinzoomen in die timeline wieder zum cursor zu springen. den gabs vor dem refactoring schonmal funktional, design brauchen wir noch.“

Bildschirm: Übebildschirm, Timeline. Aktuelles Aussehen: `jetzt-pausiert.png` und `jetzt-spielt.png` in diesem Ordner. Vorlagen für Stil: `design/reference/timeline.png`, `design/reference/timeline-youtube.png`.

Problem: Hinein- oder weggescrollt sieht man den Cursor nicht mehr. Der Knopf „Zum Cursor“ erscheint heute nur beim Abspielen, pausiert gibt es keinen Rückweg. Außerdem sieht er wie ein Fremdkörper aus: groß, gelb wie Play, und er verdeckt eine Zeile.

Muss:
- sichtbar, sobald die Zeile mit dem Cursor nicht im Bild ist, egal ob Pause oder Wiedergabe; sonst nichts davon zu sehen
- zeigt, in welcher Richtung der Cursor liegt (darüber oder darunter), möglichst auch wo (Zeit)
- ein Tipp genügt, Ziel mindestens 48 x 48 px, einhändig neben dem Instrument zu treffen
- verdeckt keine Akkorde, Marken, Loop-Griffe oder Zeiten; liegt nie über dem YouTube-Video
- nicht mit „Zurück zu 24“ (springt zu einer Marke) oder ±5 s verwechselbar. Zum Cursor bewegt nur die Ansicht, nicht die Wiedergabe.
- Gelb gehört in der Timeline nur „klingt jetzt“ und „Loop“

Bleibt unverändert: Bedienleiste, Kopfzeile, Aussehen der Zeilen, Zoom-Knopf.

Zustände: 1. `01-pausiert-cursor-oben`: YouTube, gezoomt, weit nach unten gescrollt, Cursor bei 0:06 liegt darüber. 2. `02-spielt-cursor-unten`: Song ohne Video mit vielen Akkorden, spielt bei 2:48, die Ansicht steht weiter oben, Cursor liegt darunter. 3. `03-zurueck`: derselbe Song nach dem Tipp, Cursor im Bild, Knopf weg.

Aufgaben für Tester:
1. Du hast dich in der Timeline umgesehen. Komm zurück zu der Stelle, an der das Lied gerade steht.
2. Sag, ob die aktuelle Stelle weiter vorne oder weiter hinten liegt.
3. Spring stattdessen zur Marke 24, ohne die beiden Wege zu verwechseln.
