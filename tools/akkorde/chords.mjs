const NATURALS = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const SHARP_NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const FLAT_NAMES = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'];

const QUALITIES = {
  major: { tones: [0, 4, 7], spellings: ['', 'maj', 'dur', '6', 'add9', '69', '6/9'] },
  minor: { tones: [0, 3, 7], spellings: ['m', 'min', '-', 'm6', 'madd9'] },
  dominant7: { tones: [0, 4, 7, 10], spellings: ['7', '9', '13', '11', '7b9', '7#9', '7b5', '7b13'] },
  major7: { tones: [0, 4, 7, 11], spellings: ['maj7', 'j7', 'maj9', 'M7', 'maj13'] },
  minor7: { tones: [0, 3, 7, 10], spellings: ['m7', 'min7', '-7', 'm9', 'm11', 'min9'] },
  sus2: { tones: [0, 2, 7], spellings: ['sus2'] },
  sus4: { tones: [0, 5, 7], spellings: ['sus4', 'sus', '7sus4', '9sus4', '7sus'] },
  diminished: { tones: [0, 3, 6], spellings: ['dim', 'dim7', 'm7b5', 'o', 'o7'] },
  augmented: { tones: [0, 4, 8], spellings: ['aug', '+', '7#5', 'aug7'] },
  power: { tones: [0, 7], spellings: ['5'] },
};

const QUALITY_BY_SPELLING = new Map(
  Object.entries(QUALITIES).flatMap(([quality, { spellings }]) =>
    spellings.map((spelling) => [spelling, quality]),
  ),
);

export const SILENCE = { isSilence: true, name: 'N' };

export function parseChord(text) {
  if (text === 'N') return SILENCE;
  const match = /^([A-G])([#b]?)(.*?)(?:\/([A-G])([#b]?))?$/.exec(text);
  const quality = match && QUALITY_BY_SPELLING.get(match[3]);
  if (!quality) throw new Error(`Unbekannter Akkord: ${text}`);
  const pitch = pitchOf(match[1], match[2]);
  return {
    pitch,
    quality,
    bass: match[4] ? pitchOf(match[4], match[5]) : pitch,
    prefersFlats: match[2] === 'b',
  };
}

const pitchOf = (letter, accidental) =>
  (NATURALS[letter] + { '': 0, '#': 1, b: 11 }[accidental]) % 12;

export const tonesOf = (chord) =>
  QUALITIES[chord.quality].tones.map((tone) => (chord.pitch + tone) % 12);

export const shifted = (chord, semitones) =>
  chord.isSilence
    ? chord
    : {
        ...chord,
        pitch: (chord.pitch + semitones + 12) % 12,
        bass: (chord.bass + semitones + 12) % 12,
      };

export const isSameChord = (a, b) =>
  a.isSilence || b.isSilence
    ? a.isSilence === b.isSilence
    : a.pitch === b.pitch && a.quality === b.quality;

export const rootName = (pitch, useFlats) => (useFlats ? FLAT_NAMES : SHARP_NAMES)[pitch];

export function chordName(chord, useFlats) {
  if (chord.isSilence) return chord.name;
  return rootName(chord.pitch, useFlats) + QUALITIES[chord.quality].spellings[0];
}

export const MAJOR_AND_MINOR = SHARP_NAMES.flatMap((_, pitch) =>
  ['major', 'minor'].map((quality) => ({ pitch, quality, bass: pitch })),
);
