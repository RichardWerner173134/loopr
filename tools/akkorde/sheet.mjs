import { isSameChord, parseChord } from './chords.mjs';

export function parseSheet(text) {
  const fields = {};
  const sections = [];
  let previousBar = null;
  for (const [index, raw] of text.split(/\r?\n/).entries()) {
    const line = raw.trim();
    if (!line) continue;
    try {
      const header = /^\[(.+?)(?:\s+x(\d+))?\]$/.exec(line);
      const field = /^(\p{L}+):\s*(.*)$/u.exec(line);
      if (header) {
        sections.push({ name: header[1] === '-' ? null : header[1], repeats: Number(header[2] ?? 1), beats: [] });
      } else if (field) {
        fields[field[1].toLowerCase()] = field[2];
      } else {
        if (!sections.length) sections.push({ name: null, repeats: 1, beats: [] });
        for (const bar of line.split('|').map((part) => part.trim()).filter(Boolean)) {
          if (bar !== '%' && fields.längen === 'unbekannt') {
            sections.at(-1).beats.push(...bar.split(/\s+/).map((name) => ({ chord: parseChord(name), beats: null })));
            continue;
          }
          previousBar = bar === '%' ? previousBar : barToBeats(bar, beatsPerBar(fields));
          sections.at(-1).beats.push(...previousBar);
        }
      }
    } catch (error) {
      throw new Error(`Zeile ${index + 1}: ${error.message}`);
    }
  }
  if (!sections.some((section) => section.beats.length)) throw new Error('Das Blatt enthält keine Akkorde.');
  return { fields, sections: sections.filter((section) => section.beats.length) };
}

const beatsPerBar = (fields) => Number(fields.takt ?? 4);

function barToBeats(bar, beats) {
  const tokens = bar.split(/\s+/);
  const length = beats / tokens.length;
  let chord = null;
  return tokens.map((token) => {
    if (token !== '.') chord = parseChord(token);
    if (!chord) throw new Error('Ein Takt darf nicht mit einem Punkt beginnen.');
    return { chord, beats: length };
  });
}

export function eventsOf(sections, { isFree }) {
  const events = [];
  for (const section of sections) {
    for (let round = 0; round < (isFree ? 1 : section.repeats); round++) {
      let opensSection = true;
      for (const { chord, beats } of section.beats) {
        const last = events.at(-1);
        if (!opensSection && isSameChord(last.chord, chord)) {
          last.beats = beats === null ? null : last.beats + beats;
        } else {
          events.push({ chord, beats, section: opensSection ? section.name : null, opensSection });
        }
        opensSection = false;
      }
    }
  }
  return events;
}
