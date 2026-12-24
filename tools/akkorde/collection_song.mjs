import { parseChord } from './chords.mjs';

const SECTION_NAMES = {
  intro: 'Vorspiel',
  verse: 'Strophe',
  chorus: 'Refrain',
  bridge: 'Bridge',
  interlude: 'Zwischenspiel',
  instrumental: 'Instrumental',
  solo: 'Solo',
  outro: 'Schluss',
};

export function parseCollectionSong(text) {
  const parts = [];
  for (const token of text.trim().split(/\s+/)) {
    const label = /^<([a-z]+)(?:_\d+)?>$/.exec(token);
    if (label) {
      parts.push({ names: [SECTION_NAMES[label[1]] ?? label[1]], chords: [] });
    } else {
      if (!parts.length) parts.push({ names: [], chords: [] });
      const spelled = spelling(token);
      if (parts.at(-1).chords.at(-1) !== spelled) parts.at(-1).chords.push(spelled);
    }
  }
  return parts.some((part) => part.names.length) ? withoutRepetition(parts) : parts;
}

function withoutRepetition(parts) {
  const distinct = new Map();
  for (const { names, chords } of parts) {
    if (!chords.length) continue;
    const unit = smallestUnit(chords);
    const key = unit.join(' ');
    if (!distinct.has(key)) distinct.set(key, { names: [], chords: unit });
    const known = distinct.get(key).names;
    if (!known.includes(names[0])) known.push(names[0]);
  }
  return [...distinct.values()];
}

function smallestUnit(chords) {
  for (let length = 2; length <= chords.length / 2; length++) {
    if (chords.length % length === 0 && chords.every((chord, index) => chord === chords[index % length])) {
      return chords.slice(0, length);
    }
  }
  return chords;
}

export function spelling(token) {
  const match = /^([A-G])(s(?!us)|b)?([^/]*)(?:\/([A-G])(s|b)?)?$/.exec(token);
  if (!match) throw new Error(`Unbekannte Schreibweise in der Sammlung: ${token}`);
  const [, letter, accidental, quality, bassLetter, bassAccidental] = match;
  const pitch = (name, sign) => name + ({ s: '#', b: 'b' }[sign] ?? '');
  const chord = pitch(letter, accidental) + simplifiedQuality(quality);
  const spelled = bassLetter ? `${chord}/${pitch(bassLetter, bassAccidental)}` : chord;
  parseChord(spelled);
  return spelled;
}

function simplifiedQuality(quality) {
  if (quality.startsWith('dim')) return 'dim';
  if (quality.startsWith('aug')) return 'aug';
  if (quality.startsWith('no3d')) return '5';
  if (quality.includes('sus2')) return 'sus2';
  if (quality.includes('sus4')) return 'sus4';
  if (quality.startsWith('minmaj') || quality.startsWith('minadd') || quality === 'min') return 'm';
  if (quality.startsWith('min')) return 'm7';
  if (quality.startsWith('maj')) return 'maj7';
  return /^(7|9|11|13)/.test(quality) ? '7' : '';
}

export function sheetText({ artist, title, video, parts }) {
  const header = [
    `Titel: ${title}`,
    `Interpret: ${artist}`,
    `Video: ${video}`,
    'Ablauf: frei',
    'Längen: unbekannt',
  ];
  const body = parts.flatMap(({ names, chords }) => [`[${names.length <= 2 ? names.join(' / ') || '-' : '-'}]`, chords.join(' ')]);
  return [...header, '', ...body, ''].join('\n');
}
