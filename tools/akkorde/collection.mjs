import { createHash } from 'node:crypto';
import { createReadStream, createWriteStream, existsSync } from 'node:fs';
import { readFile, rename, writeFile } from 'node:fs/promises';
import { createInterface } from 'node:readline';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { parseCollectionSong } from './collection_song.mjs';
import { fetchJson } from './fetch.mjs';
import { artistsNamed, artistsWithIds, performersOf, simplifiedTitle } from './names.mjs';
import { videoPage } from './video.mjs';

const FOLDER = new URL('daten/', import.meta.url);
const COLLECTION = new URL('chordonomicon_v2.csv', FOLDER);
const KNOWN_TITLES = new URL('titel.json', FOLDER);
const DOWNLOAD =
  'https://huggingface.co/datasets/Musictheory94/Chordonomicon/resolve/main/chordonomicon_v2.csv';
const CHECKSUM = '9d2f4ccdc876a4e816712f128e4772b2af558c2a2923cce5be3a0364fbad9a8d';
const PARALLEL_REQUESTS = 5;
const MOST_TITLE_REQUESTS = 150;

export async function namesFor(id, name) {
  const page = encodeURIComponent(videoPage(id));
  const video = await fetchJson(`https://www.youtube.com/oembed?format=json&url=${page}`);
  const channel = video.author_name.replace(/\s+-\s+Topic$/, '');
  return [...namesIn(name), ...namesIn(video.title), { artist: channel, title: video.title }, { artist: channel, title: name }];
}

export function namesIn(title) {
  const parts = title.replace(/[([][^)\]]*[)\]]/g, '').split(/\s+[-–—|]\s+/).map((part) => part.trim()).filter(Boolean);
  if (parts.length < 2) return [];
  return [
    { artist: parts[0], title: parts[1] },
    { artist: parts[1], title: parts[0] },
  ];
}

export async function findSongs(candidates) {
  for (const { artist, title } of candidates) {
    for (const { name, entries } of await songsBy(artist)) {
      const matches = entries.filter((entry) => simplifiedTitle(entry.title) === simplifiedTitle(title));
      if (matches.length) {
        return { artist: name, title, songs: matches.map(({ chords }) => parseCollectionSong(chords)) };
      }
    }
  }
  return null;
}

export const songsBy = async (artistName) => songsOf(await artistsNamed(artistName));

export async function songsTitled(title) {
  const performers = await performersOf(title);
  const wanted = new Set([title, ...performers.map((performer) => performer.title)].map(simplifiedTitle));
  const known = await knownTitles();
  const isWanted = ({ songId }) => wanted.has(simplifiedTitle(known[songId]));
  const performerIds = new Set(performers.map(({ id }) => id));
  const entries = await entriesWhere((entry) => performerIds.has(entry.artistId) || isWanted(entry));
  const found = new Set(entries.filter(isWanted).map(({ artistId }) => artistId));
  const open = Map.groupBy(
    entries.filter(({ artistId, songId }) => !found.has(artistId) && !(songId in known)),
    ({ artistId }) => artistId,
  );
  const unchecked = [];
  let requests = 0;
  for (const [artistId, songs] of [...open].sort(([, a], [, b]) => a.length - b.length)) {
    requests += songs.length;
    if (requests <= MOST_TITLE_REQUESTS) found.add(artistId);
    else unchecked.push(artistId);
  }
  return {
    artists: (await songsOf(await artistsWithIds(found))).map(({ name, entries: songs }) => ({
      name,
      entries: songs.filter((song) => wanted.has(simplifiedTitle(song.title))),
    })),
    unchecked: (await artistsWithIds(new Set(unchecked))).map(({ name }) => name),
  };
}

async function songsOf(artists) {
  if (!artists.length) return [];
  const entries = await entriesBy(new Set(artists.map(({ id }) => id)));
  const titles = await titlesOf(entries.map((entry) => entry.songId));
  return artists.map(({ id, name }) => ({
    name,
    entries: entries
      .filter((entry) => entry.artistId === id && titles[entry.songId])
      .map((entry) => ({ title: titles[entry.songId], chords: entry.chords })),
  }));
}

async function downloadOnce() {
  if (existsSync(COLLECTION)) return;
  console.log('Lade die Akkordsammlung einmalig herunter (264 MB) …');
  const response = await fetch(DOWNLOAD);
  if (!response.ok) throw new Error(`Akkordsammlung nicht erreichbar (${response.status}).`);
  const partial = new URL('download.part', FOLDER);
  const hash = createHash('sha256');
  await pipeline(
    Readable.fromWeb(response.body),
    async function* (chunks) {
      for await (const chunk of chunks) {
        hash.update(chunk);
        yield chunk;
      }
    },
    createWriteStream(partial),
  );
  if (hash.digest('hex') !== CHECKSUM) throw new Error('Die Akkordsammlung kam beschädigt oder verändert an.');
  await rename(partial, COLLECTION);
}

const entriesBy = (artistIds) => entriesWhere(({ artistId }) => artistIds.has(artistId));

async function entriesWhere(isMatch) {
  await downloadOnce();
  const entries = [];
  for await (const line of createInterface({ input: createReadStream(COLLECTION) })) {
    const columns = line.split(',');
    const entry = { artistId: columns.at(-1).trim(), songId: columns.at(-2), chords: columns[1] };
    if (entry.songId && isMatch(entry)) entries.push(entry);
  }
  return entries;
}

const knownTitles = async () => (existsSync(KNOWN_TITLES) ? JSON.parse(await readFile(KNOWN_TITLES, 'utf8')) : {});

async function titlesOf(songIds) {
  const known = await knownTitles();
  const open = [...new Set(songIds)].filter((id) => !(id in known));
  while (open.length) {
    await Promise.all(
      open.splice(0, PARALLEL_REQUESTS).map(async (id) => {
        const track = encodeURIComponent(`https://open.spotify.com/track/${id}`);
        known[id] = (await fetchJson(`https://open.spotify.com/oembed?url=${track}`, { ifMissing: { title: '' } })).title;
      }),
    ).finally(() => writeFile(KNOWN_TITLES, JSON.stringify(known, null, 1)));
  }
  return known;
}
