import { songsBy, songsTitled } from './collection.mjs';
import { bestMatches, simplifiedTitle } from './names.mjs';
import { splitName } from './song.mjs';

const USAGE = 'Aufruf: node tools/akkorde/suchen.mjs "<Interpret, Titel oder beides>"';

async function main(words) {
  const text = words.join(' ').trim();
  if (!text) throw new Error(USAGE);
  console.log('Suche …');
  const { artist, title } = splitName(text);
  if (artist) return showSong(await songsBy(artist), title);
  const { artists, unchecked } = await songsTitled(text);
  const byTitle = namesOf(artists);
  const byArtist = namesOf(await songsBy(text)).filter((name) => !byTitle.includes(name));
  show('Songs mit diesem Titel', byTitle);
  show('Songs von diesem Interpreten', byArtist);
  if (byTitle.length || byArtist.length) return showUnchecked(unchecked, text);
  for (const [possibleArtist, possibleTitle] of splitsOf(text.split(/\s+/))) {
    const names = namesOf(withTitle(await songsBy(possibleArtist), possibleTitle));
    if (names.length) return show('Passende Songs', names);
  }
  showUnchecked(unchecked, text);
  throw new Error(`Nichts gefunden zu „${text}“.`);
}

function splitsOf(words) {
  const cuts = words.slice(1).map((_, index) => [words.slice(0, index + 1).join(' '), words.slice(index + 1).join(' ')]);
  return [...cuts, ...cuts.map(([first, second]) => [second, first])];
}

function withTitle(artists, title) {
  return artists.map(({ name, entries }) => {
    const partial = entries.filter((entry) => simplifiedTitle(entry.title).includes(simplifiedTitle(title)));
    const rows = entries.map((entry, id) => ({ id, text: entry.title, entry }));
    return { name, entries: partial.length ? partial : bestMatches(rows, title, simplifiedTitle).map(({ entry }) => entry) };
  });
}

function showSong(artists, title) {
  const names = namesOf(withTitle(artists, title));
  if (names.length) return show('Passende Songs', names);
  const others = namesOf(artists);
  if (!others.length) throw new Error('Von diesem Interpreten ist nichts in der Sammlung.');
  console.log(`„${title}“ ist nicht dabei.`);
  show('Songs von diesem Interpreten', others);
}

function showUnchecked(names, title) {
  if (!names.length) return;
  show('Haben den Titel auch gesungen, aber noch nicht geprüft', names.slice(0, 15));
  console.log(`Prüfen mit: node tools/akkorde/suchen.mjs "${names[0]} - ${title}"`);
}

const namesOf = (artists) =>
  [
    ...new Set(artists.flatMap(({ name, entries }) => entries.map(({ title }) => `${name} - ${title.replace(/\s+-\s.*$/, '')}`))),
  ].sort((a, b) => a.localeCompare(b, 'de'));

function show(heading, names) {
  if (names.length) console.log([`\n${heading}:`, ...names.map((name) => `  ${name}`)].join('\n'));
}

main(process.argv.slice(2)).catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
