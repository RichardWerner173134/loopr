# Beispielsong per Befehl erzeugen

Im Projektordner, beide Angaben in Anführungszeichen:

```
node tools/akkorde/erzeugen.mjs "<youtube-link>" "<Name in der App>"
```

Danach die entstandene `tools/akkorde/songs/….loopr.json` aufs Handy bringen und in der App über ⋮ und „Songs importieren“ einlesen. Einen Song mit demselben Video überspringt der Import, dann vorher in der App löschen.

Beim Namen `"Interpret - Titel"` landet beides getrennt in der App. Das hilft auch, wenn der Song nicht gefunden wird.

Nachsehen, was in der Sammlung steht, nach Interpret, Titel oder beidem. Kleine Tippfehler sind erlaubt:

```
node tools/akkorde/suchen.mjs "oasis wonderwall"
```

Eine gefundene Zeile lässt sich direkt als Name beim Erzeugen verwenden.

Das Skript lädt den Ton, sucht die Akkorde in einer von Menschen erstellten Sammlung und findet durch Abhören, wann welcher Akkord kommt. Ohne KI. Gebraucht werden Windows, Node und Chrome oder Edge. Unsichere Stellen stehen in der Notiz des Songs. Passen die Akkorde nicht zur Aufnahme, schreibt es nichts.

## Weihnachtslieder

In `volkslieder/` liegen zehn fertige Blätter. Der Befehl erkennt sie am Namen, etwa `"O Tannenbaum"`, und passt Tonart und Zahl der Strophen an die Aufnahme an.

## Genauer mit eigenem Blatt

Die Sammlung ist nur ein Entwurf, mit Takten wird das Ergebnis besser. Das Blatt liegt als Textdatei in `songs/`. Gehört eins zum Video, nimmt derselbe Befehl das Blatt statt der Sammlung. Löschen heißt: neu suchen.

```
Interpret: Meine Band
Video: https://www.youtube.com/watch?v=…

[Strophe x2]
D | % | Bm7 | %
[Refrain]
Em . . A | D
```

- `|` oder eine neue Zeile trennt Takte, `%` wiederholt den letzten Takt.
- Mehrere Akkorde teilen sich den Takt gleichmäßig, ein `.` hält den Akkord einen Schlag länger. `N` heißt: kein Akkord.
- Namen sind englisch: `B` ist das deutsche H, `Bb` das deutsche B. Die Tonart darf abweichen.
- `Takt: 3` für einen Dreivierteltakt, `Tempo: 120`, falls das Tempo falsch erkannt wird.
- `Ablauf: frei`: Das Skript findet selbst, wie oft welcher Teil kommt.
- `Längen: unbekannt`: Das Skript findet selbst, wie lange jeder Akkord dauert.

## Was wo liegt

- `songs/`: Blätter und fertige Songs.
- `daten/`: alles Heruntergeladene, darf jederzeit gelöscht werden. Der Ton der Videos, die Akkordsammlung (264 MB), Namenslisten und `yt-dlp.exe`, das freie Programm [yt-dlp](https://github.com/yt-dlp/yt-dlp), das den Ton von YouTube holt. Das Skript lädt es von der offiziellen GitHub-Seite und vergleicht die Prüfsumme.

Beide Ordner kommen nicht ins Git.

YouTube erlaubt das Herunterladen in seinen Nutzungsbedingungen nicht. Nur am PC benutzen, nicht in die App einbauen.

Die Akkorde stammen aus [Chordonomicon](https://arxiv.org/abs/2410.22046) (CC BY-NC 4.0, nur nicht kommerziell), geladen aus einer [öffentlichen Kopie](https://huggingface.co/datasets/Musictheory94/Chordonomicon). Interpreten und ihre Songs kommen von Wikidata, einmalig geladen über [QLever](https://qlever.dev), Titel von den öffentlichen Einbett-Schnittstellen von YouTube und Spotify.

Tests: `node --test tools/akkorde/akkorde.test.mjs`
