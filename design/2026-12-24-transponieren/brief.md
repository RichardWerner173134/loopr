# Akkorde transponieren

Der User: „ich lerne das meiste immer erst in c-dur … wenn man dann aber doch mal zusammen musizieren möchte, geht das dann nicht, wenn jemand die originaltonart verwendet. Ich brauche irgendeine Art zu transponieren.“
Fall 1: „höre in der originaltonart zu (im youtube video), und schreibe die akkorde ran, danach spiele ich das in cdur (oder auch in original, oder was ganz anderes, sollte alles gehen)“
Fall 2: „höre den in original und schreibe die akkorde dran, als wäre es cdur. danach prüfe ich mit instrument und transponiere meine cdur akkorde in die original tonart.“
Antworten auf Rückfragen: „kein kapo, keine gitarrenfeatures. ton aus dem audio soll nicht verändert werden. transponieren nur in der notation“, „es muss ja eigentlich nur jeder akkord +-x halbtöne rechnen“. Das Original findet er gern über einen einzelnen Akkord, die Tonart oder durch Durchprobieren.

Bildschirm: Übebildschirm. Aussehen und Stil: `design/reference/timeline.png`, `timeline-youtube.png`, `control-bar.png`. HTML-Vorlage: `design/2026-12-23-timeline-2/run-3/01-song-mit-loop.html` und `02-youtube.html`.

Muss:
- alle Akkorde eines Songs zusammen verschieben, −11 bis +11 Halbtöne, jederzeit umkehrbar; nichts geht verloren, ein Weg zurück zur geschriebenen Fassung
- Wirkung sofort an echten Akkorden sehen, bevor oder während man wählt; Wiedergabe läuft weiter
- klar, dass nur die Akkordnamen wechseln und nicht der Klang
- beim Üben erkennbar, ob man die geschriebene oder eine verschobene Fassung sieht; ohne Transponieren stört nichts
- im Alltag höchstens zwei Tipps zwischen „C“ und „Original“
- Bedienleiste, Zeilen und Zoom bleiben; ein neuer Zugang darf dazukommen. Nichts über dem YouTube-Video. Am unteren Rand 48 px Navigationsleiste frei lassen. Tippflächen mindestens 48 px. Anfängersprache, Schreibweise wie in der App: A, B, C, F#, Bb.

Zustände (Beispiel stimmt musikalisch: A E F#m D = C G Am F, also +3 bzw. −3): 1. `01-nach-c`: YouTube-Song, in A mitgeschrieben, wird gerade nach C verschoben. 2. `02-original-finden`: Song ohne Video, als C G Am F geschrieben, der User merkt am Instrument, dass das erste C in echt ein A ist, und stellt das ein. 3. `03-ueben`: Übebildschirm danach, transponiert, spielt.

Aufgaben für Tester: 1. Du hast den Song in A mitgeschrieben und willst ihn in C spielen. 2. Du hast alles in C geschrieben, der erste Akkord klingt aber wie ein A. Bring alle Akkorde ins Original. 3. Sag beim Üben, ob du gerade die Originalakkorde siehst, und wechsle zur anderen Fassung.
