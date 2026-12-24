import { existsSync } from 'node:fs';
import { readFile, writeFile } from 'node:fs/promises';

const SERVICE = 'https://qlever.dev/api/wikidata';
const PREFIXES =
  'PREFIX wdt: <http://www.wikidata.org/prop/direct/> PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>';
const ARTISTS = {
  file: new URL('daten/interpreten.tsv', import.meta.url),
  query: 'SELECT DISTINCT ?id ?name WHERE { ?artist wdt:P1902 ?id; rdfs:label ?name . FILTER(LANG(?name) IN ("en", "mul")) }',
};
const TITLES = {
  file: new URL('daten/songtitel.tsv', import.meta.url),
  query:
    'SELECT DISTINCT ?id ?name WHERE { ?song wdt:P175 ?artist; rdfs:label ?name . ?artist wdt:P1902 ?id . FILTER(LANG(?name) IN ("en", "mul")) }',
};

export async function artistsNamed(name) {
  return bestMatches(await load(ARTISTS), name, simplifiedArtist).map(({ id, text }) => ({ id, name: text }));
}

export async function artistsWithIds(ids) {
  const names = new Map((await load(ARTISTS)).map(({ id, text }) => [id, text]));
  return [...ids].map((id) => ({ id, name: names.get(id) ?? 'Unbekannt' }));
}

export async function performersOf(title) {
  const titles = new Map(bestMatches(await load(TITLES), title, simplifiedTitle).map(({ id, text }) => [id, text]));
  const names = new Map((await load(ARTISTS)).map(({ id, text }) => [id, text]));
  return [...titles].filter(([id]) => names.has(id)).map(([id, text]) => ({ id, name: names.get(id), title: text }));
}

export function bestMatches(rows, wanted, simplify) {
  const target = simplify(wanted);
  if (!target) return [];
  let allowed = Math.floor(target.length / 4);
  let best = [];
  for (const row of rows) {
    const candidate = simplify(row.text);
    if (!candidate || Math.abs(candidate.length - target.length) > allowed) continue;
    const distance = candidate === target ? 0 : editDistance(candidate, target);
    if (distance > allowed) continue;
    if (distance < allowed) best = [];
    allowed = distance;
    best.push(row);
  }
  return [...new Map(best.map((row) => [row.id, row])).values()];
}

export const simplifiedTitle = (title = '') =>
  title
    .replace(/[([][^)\]]*[)\]]/g, '')
    .replace(/\s+-\s.*$/, '')
    .normalize('NFKD')
    .toLowerCase()
    .replace(/[^\p{L}\p{N}]/gu, '');

const simplifiedArtist = (name) => simplifiedTitle(name.replace(/^the\s+/i, ''));

export function editDistance(a, b) {
  let beforePrevious = [];
  let previous = Array.from({ length: b.length + 1 }, (_, index) => index);
  for (let i = 1; i <= a.length; i++) {
    const current = [i];
    for (let j = 1; j <= b.length; j++) {
      const isSwap = i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1];
      current.push(
        Math.min(
          previous[j] + 1,
          current[j - 1] + 1,
          previous[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1),
          isSwap ? beforePrevious[j - 2] + 1 : Infinity,
        ),
      );
    }
    [beforePrevious, previous] = [previous, current];
  }
  return previous[b.length];
}

const loaded = new Map();

async function load({ file, query }) {
  if (!loaded.has(file)) {
    if (!existsSync(file)) await download(file, query);
    loaded.set(file, parseRows(await readFile(file, 'utf8')));
  }
  return loaded.get(file);
}

function parseRows(table) {
  return table
    .split('\n')
    .map((line) => /^"([A-Za-z0-9]{22})"\t"(.+)"@\w+\s*$/.exec(line))
    .filter(Boolean)
    .map(([, id, text]) => ({ id, text: text.replace(/\\(.)/g, '$1') }));
}

async function download(file, query) {
  console.log('Lade einmalig eine Namensliste …');
  const response = await fetch(SERVICE, {
    method: 'POST',
    headers: { 'User-Agent': 'chord-sheet-lookup/0.1', Accept: 'text/tab-separated-values' },
    body: new URLSearchParams({ query: `${PREFIXES} ${query}` }),
  });
  const table = response.ok ? await response.text() : '';
  if (parseRows(table).length < 1000) throw new Error(`Die Namensliste ist nicht abrufbar (${response.status}). Bitte später noch einmal versuchen.`);
  await writeFile(file, table);
}
