import { isSameChord, rootName, tonesOf } from './chords.mjs';

const FLAT_MAJOR_KEYS = [1, 3, 5, 8, 10];

export function toLibrary({ title, artist, video, placed }) {
  const milliseconds = (seconds) => Math.max(0, Math.round(seconds * 1000));
  const useFlats = prefersFlats(placed);
  const doubtful = placed.filter((entry) => entry.isDoubtful && !entry.chord.isSilence);
  return {
    format: 'loopr',
    version: 1,
    folders: [],
    songs: [
      {
        title,
        ...(artist && { artist }),
        ...(doubtful.length && {
          note: `Bitte nachhören: ${doubtful.map(({ from }) => clock(from)).join(', ')}`,
        }),
        youtube: video,
        markers: placed
          .filter((entry) => entry.opensSection)
          .filter((entry, index, openings) => entry.section && entry.section !== openings[index - 1]?.section)
          .map((entry) => ({ at: milliseconds(entry.from), name: entry.section })),
        loops: [],
        chords: placed
          .filter((entry, index) => !entry.chord.isSilence && !(index && isSameChord(placed[index - 1].chord, entry.chord)))
          .map(({ chord, from }) => ({
            at: milliseconds(from),
            root: rootName(chord.pitch, useFlats),
            quality: chord.quality,
          })),
      },
    ],
  };
}

export function clock(seconds) {
  const whole = Math.max(0, Math.floor(seconds));
  return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, '0')}`;
}

export function splitName(name) {
  const [, artist, title] = /^(.+?)\s+[-–—]\s+(.+)$/.exec(name.trim()) ?? [];
  return title ? { artist, title } : { title: name.trim() };
}

export const fileName = (name) =>
  name.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, '-').replace(/^-|-$/g, '') || 'song';

function prefersFlats(placed) {
  const weights = new Float64Array(12);
  for (const { chord, from, to } of placed) {
    if (!chord.isSilence) for (const tone of tonesOf(chord)) weights[tone] += to - from;
  }
  const scale = [0, 2, 4, 5, 7, 9, 11];
  const scores = weights.map((_, key) => scale.reduce((sum, step) => sum + weights[(key + step) % 12], weights[key] * 0.5));
  return FLAT_MAJOR_KEYS.includes(scores.indexOf(Math.max(...scores)));
}
