import { mkdir, readFile, readdir, writeFile } from 'node:fs/promises';
import { relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { align } from './align.mjs';
import { decodeAudio } from './audio.mjs';
import { chordName } from './chords.mjs';
import { findSongs, namesFor } from './collection.mjs';
import { sheetText } from './collection_song.mjs';
import { analyse } from './features.mjs';
import { bestMatches, simplifiedTitle } from './names.mjs';
import { eventsOf, parseSheet } from './sheet.mjs';
import { clock, fileName, splitName, toLibrary } from './song.mjs';
import { audioOf, videoId, videoPage } from './video.mjs';

const RELIABLE_AGREEMENT = { knownLengths: 0.5, unknownLengths: 0.62 };
const SONGS = fileURLToPath(new URL('songs/', import.meta.url));
const FOLK_SONGS = fileURLToPath(new URL('volkslieder/', import.meta.url));
const USAGE = 'Aufruf: node tools/akkorde/erzeugen.mjs "<youtube-link>" "<Name in der App>"';

async function main([link, name, ...others]) {
  if (!link || !name?.trim() || others.length) throw new Error(USAGE);
  const id = videoId(link);
  await mkdir(SONGS, { recursive: true });
  const ownSheet = (await findSheet(id)) ?? (await findFolkSong(id, name));
  if (ownSheet) console.log(`Nutze das Blatt ${shown(ownSheet.path)}`);
  const candidates = ownSheet ? [ownSheet] : await sheetsFromCollection(id, name);
  const features = analyse(await decodeAudio(await audioOf(id)));
  const best = candidates
    .map((sheet) => ({ ...sheet, ...place(sheet.text, features) }))
    .reduce((a, b) => (b.agreement > a.agreement ? b : a));
  report(best);
  const required = best.fields.längen === 'unbekannt' ? RELIABLE_AGREEMENT.unknownLengths : RELIABLE_AGREEMENT.knownLengths;
  if (best.agreement < required) {
    throw new Error(`Die Akkorde passen nicht zur Aufnahme, es wurde nichts geschrieben.\n${ownSheetHint(best.path)}`);
  }
  if (!ownSheet) await writeFile(best.path, best.text);
  const { artist = best.fields.interpret, title } = splitName(name);
  const library = toLibrary({ title, artist, video: id, placed: best.placed });
  const target = (best.resultPath ?? best.path).replace(/\.txt$/, '.loopr.json');
  await writeFile(target, JSON.stringify(library, null, 1) + '\n');
  console.log(`\nFertig, jetzt in der App importieren: ${shown(target)}`);
}

async function findSheet(id) {
  for (const file of (await readdir(SONGS)).filter((entry) => entry.endsWith('.txt'))) {
    const path = SONGS + file;
    const text = await readFile(path, 'utf8');
    const video = /^\s*Video:\s*(\S+)/m.exec(text)?.[1];
    if (video && videoId(video) === id) return { path, text };
  }
  return null;
}

async function findFolkSong(id, name) {
  const rows = await Promise.all(
    (await readdir(FOLK_SONGS)).map(async (file) => {
      const sheet = await readFile(FOLK_SONGS + file, 'utf8');
      return { id: file, text: parseSheet(sheet).fields.titel, sheet };
    }),
  );
  const { title } = splitName(name);
  const match = bestMatches(rows, title, simplifiedTitle)[0] ?? rows.find(({ text }) => startsAlike(text, title));
  return match ? { path: FOLK_SONGS + match.id, text: match.sheet, resultPath: `${SONGS}${fileName(name)}-${id}.txt` } : null;
}

function startsAlike(first, second) {
  const [short, long] = [first, second].map(simplifiedTitle).sort((a, b) => a.length - b.length);
  return short.length > 8 && long.startsWith(short);
}

async function sheetsFromCollection(id, name) {
  const path = await freeSheetPath(id, name);
  const found = await findSongs(await namesFor(id, name));
  if (!found) throw new Error(`Der Song wurde in der Akkordsammlung nicht gefunden.\nNachsehen, was es gibt: node tools/akkorde/suchen.mjs "<Interpret oder Titel>"\n${ownSheetHint(path)}`);
  console.log(`In der Sammlung gefunden: ${found.artist} – ${found.title}`);
  return found.songs.map((parts) => ({ path, text: sheetText({ ...found, video: videoPage(id), parts }) }));
}

async function freeSheetPath(id, name) {
  const wanted = `${fileName(name)}.txt`;
  return SONGS + ((await readdir(SONGS)).includes(wanted) ? wanted.replace(/\.txt$/, `-${id}.txt`) : wanted);
}

const ownSheetHint = (path) => `Mit einem Blatt mit Takten in ${shown(path)} geht es trotzdem, siehe tools/akkorde/README.md.`;

const shown = (path) => relative(process.cwd(), path).replaceAll('\\', '/');

function place(text, features) {
  const { fields, sections } = parseSheet(text);
  const isFree = fields.ablauf === 'frei';
  const tempo = fields.tempo ? Number(fields.tempo) : null;
  return { fields, ...align(features, eventsOf(sections, { isFree }), { isFree, tempo }) };
}

function report({ placed, agreement }) {
  console.log(`Übereinstimmung mit der Aufnahme: ${Math.round(agreement * 100)} %`);
  const doubtful = placed.filter(({ chord, isDoubtful }) => isDoubtful && !chord.isSilence);
  if (!doubtful.length) return;
  const places = doubtful.map(({ chord, from }) => `${clock(from)} ${chordName(chord, chord.prefersFlats)}`);
  console.log(`Bitte nachhören: ${places.join(', ')}`);
}

main(process.argv.slice(2)).catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
