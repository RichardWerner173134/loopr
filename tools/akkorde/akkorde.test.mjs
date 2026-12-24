import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import { align } from './align.mjs';
import { SAMPLE_RATE } from './audio.mjs';
import { chordName, parseChord, tonesOf } from './chords.mjs';
import { namesIn } from './collection.mjs';
import { parseCollectionSong, sheetText, spelling } from './collection_song.mjs';
import { analyse } from './features.mjs';
import { bestMatches, simplifiedTitle } from './names.mjs';
import { eventsOf, parseSheet } from './sheet.mjs';
import { fileName, splitName, toLibrary } from './song.mjs';
import { videoId } from './video.mjs';

const SHEET = `Titel: Probe
Video: https://www.youtube.com/watch?v=abcdefghijk&t=3
[Strophe]
C | Am | F | G
[Refrain]
F G | Em Am | Dm | G7`;

const VERSE = ['C', 'Am', 'F', 'G'].map((name) => [name, 4]);
const CHORUS = [['F', 2], ['G', 2], ['Em', 2], ['Am', 2], ['Dm', 4], ['G7', 4]];
const BEAT = 0.52;
const LEAD_IN = 1.3;

function perform(chords, semitones = 0) {
  const beats = chords.reduce((sum, [, count]) => sum + count, 0);
  const samples = new Float32Array(Math.ceil((LEAD_IN + beats * BEAT + 1) * SAMPLE_RATE));
  const starts = [];
  let beat = 0;
  for (const [name, count] of chords) {
    const chord = parseChord(name);
    starts.push(LEAD_IN + beat * BEAT);
    for (let i = 0; i < count; i++, beat++) {
      const from = Math.round((LEAD_IN + beat * BEAT) * SAMPLE_RATE);
      const notes = [36 + chord.pitch, ...tonesOf(chord).map((tone) => 60 + tone)];
      for (const note of notes) {
        const step = (2 * Math.PI * 440 * 2 ** ((note + semitones - 69) / 12)) / SAMPLE_RATE;
        for (let n = 0; n < BEAT * SAMPLE_RATE; n++) {
          const fade = Math.min(1, n / 60) * Math.exp((-2.5 * n) / SAMPLE_RATE);
          samples[from + n] += 0.1 * fade * (Math.sin(step * n) + 0.5 * Math.sin(2 * step * n));
        }
      }
    }
  }
  return { samples, starts };
}

function place(sheet, samples, isFree) {
  return align(analyse(samples), eventsOf(parseSheet(sheet).sections, { isFree }), { isFree, tempo: null });
}

function assertStarts(placed, expected) {
  assert.equal(placed.length, expected.length);
  for (const [index, start] of expected.entries()) {
    assert.ok(Math.abs(placed[index].from - start) < 0.15, `${index}: ${placed[index].from} statt ${start}`);
  }
}

test('findet jeden Wechsel und die Tonart der Aufnahme', () => {
  const { samples, starts } = perform([...VERSE, ...CHORUS], 3);
  const { placed, key, agreement } = place(SHEET, samples, false);
  assert.equal(key, 3);
  assert.ok(agreement > 0.8);
  assertStarts(placed, starts);
});

test('findet bei freiem Ablauf selbst heraus, welcher Teil wann kommt', () => {
  const { samples, starts } = perform([...VERSE, ...VERSE, ...CHORUS, ...VERSE, ...CHORUS]);
  const { placed } = place(SHEET, samples, true);
  assertStarts(placed, starts);
  assert.deepEqual(
    placed.filter((entry) => entry.opensSection).map((entry) => entry.section),
    ['Strophe', 'Strophe', 'Refrain', 'Strophe', 'Refrain'],
  );
});

test('liest Wiederholungen, Punkte und halbe Takte', () => {
  const { sections } = parseSheet('Takt: 4\n[A x2]\nC . . G | % | Bb/D');
  const events = eventsOf(sections, { isFree: false });
  assert.deepEqual(events.map(({ beats }) => beats), [3, 1, 3, 1, 4, 3, 1, 3, 1, 4]);
  assert.equal(events[4].chord.bass, 2);
});

test('nennt die Zeile eines unbekannten Akkords', () => {
  assert.throws(() => parseSheet('Titel: X\nC | H7'), /Zeile 2: Unbekannter Akkord: H7/);
});

test('legt Teile als Marken und unsichere Stellen als Notiz ab', () => {
  const chord = parseChord('A#');
  const placed = [{ chord, from: 1, to: 3, section: 'A', opensSection: true, isDoubtful: true }];
  const { songs } = toLibrary({ title: 'X', video: 'abcdefghijk', placed });
  assert.deepEqual(songs[0].markers, [{ at: 1000, name: 'A' }]);
  assert.deepEqual(songs[0].chords, [{ at: 1000, root: 'Bb', quality: 'major' }]);
  assert.equal(songs[0].note, 'Bitte nachhören: 0:01');
});

test('erkennt übliche YouTube-Links', () => {
  const links = [
    'https://youtu.be/abcdefghijk?si=x',
    'https://www.youtube.com/watch?v=abcdefghijk&list=RDabcdefghijk&start_radio=1',
    'https://www.youtube.com/watch?list=RDxyz&v=abcdefghijk',
    'abcdefghijk',
  ];
  for (const link of links) {
    assert.equal(videoId(link), 'abcdefghijk');
  }
});

test('findet auch Akkordlängen, die im Blatt fehlen', () => {
  const { samples, starts } = perform([...VERSE, ...VERSE, ...CHORUS]);
  const sheet = 'Längen: unbekannt\n[Strophe]\nC Am F G\n[Refrain]\nF G Em Am Dm G7';
  assertStarts(place(sheet, samples, true).placed, starts);
});

test('übersetzt die Schreibweise der Sammlung', () => {
  const tokens = ['Fsmin', 'Csus2', 'Fssus2', 'Bb13b9', 'Cadd9', 'Bminadd13', 'A/Cs', 'Eno3d', 'Emaj9', 'Csmin11'];
  assert.deepEqual(tokens.map(spelling), ['F#m', 'Csus2', 'F#sus2', 'Bb7', 'C', 'Bm', 'A/C#', 'E5', 'Emaj7', 'C#m7']);
});

test('fasst Teile mit denselben Akkorden zusammen', () => {
  const parts = parseCollectionSong('<intro_1> A E <verse_1> A E A E <chorus_1> D A <verse_2> A E');
  assert.deepEqual(parts, [
    { names: ['Vorspiel', 'Strophe'], chords: ['A', 'E'] },
    { names: ['Refrain'], chords: ['D', 'A'] },
  ]);
  const { sections } = parseSheet(sheetText({ artist: 'X', title: 'Y', video: 'abcdefghijk', parts }));
  assert.deepEqual(sections.map(({ name }) => name), ['Vorspiel / Strophe', 'Refrain']);
});

test('liest Interpret und Titel in beiden Reihenfolgen', () => {
  assert.deepEqual(namesIn('Misty - Ella Fitzgerald (Lyrics)')[1], { artist: 'Ella Fitzgerald', title: 'Misty' });
  assert.equal(simplifiedTitle('Wonderwall - Remastered'), simplifiedTitle('wonderwall'));
});

test('trennt den Namen in der App nur an einem freistehenden Strich', () => {
  assert.deepEqual(splitName('The Beatles - Yesterday (Live)'), { artist: 'The Beatles', title: 'Yesterday (Live)' });
  assert.deepEqual(splitName('Ob-La-Di'), { title: 'Ob-La-Di' });
  assert.deepEqual(namesIn('Ob-La-Di'), []);
  assert.equal(fileName('Für Elise (Live)!'), 'für-elise-live');
});

test('verzeiht kleine Tippfehler, verwechselt aber keine Namen', () => {
  const rows = ['Oasis', 'The Beatles', 'ABBA'].map((text, id) => ({ id, text }));
  const found = (wanted) => bestMatches(rows, wanted, simplifiedTitle).map(({ text }) => text);
  assert.deepEqual(found('oassis'), ['Oasis']);
  assert.deepEqual(found('The Beatels'), ['The Beatles']);
  assert.deepEqual(found('Queen'), []);
  assert.deepEqual(found('ACDC'), []);
});

test('findet die Strophen jedes Volkslieds in einer anderen Tonart', () => {
  const folder = new URL('volkslieder/', import.meta.url);
  for (const file of readdirSync(folder)) {
    const sheet = readFileSync(new URL(file, folder), 'utf8');
    const events = eventsOf(parseSheet(sheet).sections, { isFree: true });
    const verse = events.map(({ chord, beats }) => [chord.name ?? chordName(chord, true), beats]);
    const { samples } = perform([...verse, ...verse], 2);
    const { agreement, key } = place(sheet, samples, true);
    assert.ok(agreement > 0.7, `${file}: ${agreement}`);
    assert.equal(key, 2, file);
  }
});
