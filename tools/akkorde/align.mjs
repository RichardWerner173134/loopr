import { MAJOR_AND_MINOR, shifted, tonesOf } from './chords.mjs';
import { FRAME_SECONDS } from './features.mjs';

const BASS_SHARE = 0.35;
const SEVENTH_WEIGHT = 0.6;
const CHANGE_REWARD = 0.6;
const ONSET_REWARD = 0.5;
const JUMP_COST = 1.5;
const REPEAT_COST = 0.3;
const COARSE = 4;
const TEMPO_STEP = 1.02;
const KEY_CANDIDATES = 3;
const LIKELY_LENGTHS = [[4, 0], [2, 0.1], [8, 0.2], [1, 0.4], [3, 0.5], [6, 0.5]];
const WINDOW_LEAD_SECONDS = 0.075;

export function align(features, events, { isFree, tempo }) {
  const coarse = shrink(features, COARSE);
  const keys = likelyKeys(features, events);
  const periods = tempo ? [60 / tempo] : tempoCandidates();
  let best = null;
  for (const key of keys) {
    const model = createModel(coarse, events, key, isFree, FRAME_SECONDS * COARSE);
    for (const period of periods) {
      const score = findPath(model, period, { onlyScore: true });
      if (!best || score > best.score) best = { score, key, period };
    }
  }
  if (!Number.isFinite(best.score)) throw new Error('Die Akkorde passen zeitlich nicht in die Aufnahme.');
  const model = createModel(features, events, best.key, isFree, FRAME_SECONDS);
  const fine = [0.98, 0.99, 1, 1.01, 1.02]
    .map((factor) => best.period * factor)
    .map((period) => ({ period, score: findPath(model, period, { onlyScore: true }) }))
    .reduce((a, b) => (b.score > a.score ? b : a));
  const path = findPath(model, fine.period, { onlyScore: false });
  return { key: best.key, tempo: 60 / fine.period, ...describe(model, path) };
}

function tempoCandidates() {
  const periods = [];
  for (let tempo = 55; tempo <= 200; tempo *= TEMPO_STEP) periods.push(60 / tempo);
  return periods;
}

function shrink({ treble, bass, onsets }, factor) {
  const average = (frames) => {
    const result = [];
    for (let t = 0; t < frames.length; t += factor) {
      const group = frames.slice(t, t + factor);
      result.push(Float32Array.from({ length: 12 }, (_, p) => group.reduce((sum, f) => sum + f[p], 0) / group.length));
    }
    return result;
  };
  const strongest = [];
  for (let t = 0; t < onsets.length; t += factor) strongest.push(Math.max(...onsets.slice(t, t + factor)));
  return { treble: average(treble), bass: average(bass), onsets: strongest };
}

function likelyKeys({ treble }, events) {
  const heard = new Float64Array(12);
  for (const frame of treble) for (let p = 0; p < 12; p++) heard[p] += frame[p];
  const written = new Float64Array(12);
  for (const { chord, beats } of events) {
    if (!chord.isSilence) for (const tone of tonesOf(chord)) written[tone] += beats ?? 1;
  }
  const mean = (values) => values.reduce((a, b) => a + b, 0) / 12;
  const [heardMean, writtenMean] = [mean(heard), mean(written)];
  return Array.from({ length: 12 }, (_, key) => ({
    key,
    match: written.reduce(
      (sum, value, p) => sum + (value - writtenMean) * (heard[(p + key) % 12] - heardMean),
      0,
    ),
  }))
    .sort((a, b) => b.match - a.match)
    .slice(0, KEY_CANDIDATES)
    .map(({ key }) => key);
}

function chordMatcher(chord) {
  const template = new Float64Array(12);
  for (const [index, tone] of tonesOf(chord).entries()) template[tone] = index < 3 ? 1 : SEVENTH_WEIGHT;
  const mean = template.reduce((a, b) => a + b, 0) / 12;
  const centered = template.map((value) => value - mean);
  const length = Math.hypot(...centered);
  return (treble, bass) => {
    let match = 0;
    for (let p = 0; p < 12; p++) match += (centered[p] / length) * treble[p];
    const root = Math.max(bass[chord.bass], 0.7 * bass[chord.pitch]);
    return match + BASS_SHARE * (root - 0.29);
  };
}

function createModel({ treble, bass, onsets }, events, key, isFree, frameSeconds) {
  const frames = treble.length;
  const references = MAJOR_AND_MINOR.map(chordMatcher).map((match) =>
    Float64Array.from(treble, (frame, t) => match(frame, bass[t])),
  );
  const average = Float64Array.from({ length: frames }, (_, t) => {
    const sorted = references.map((scores) => scores[t]).sort((a, b) => b - a);
    return (sorted[1] + sorted[2] + sorted[3] + sorted[4]) / 4;
  });
  const sums = new Map();
  const sounding = events.map(({ chord }) => shifted(chord, key));
  const totals = sounding.map((chord) => {
    const id = chord.isSilence ? 'N' : `${chord.pitch}/${chord.quality}/${chord.bass}`;
    if (!sums.has(id)) {
      const match = chord.isSilence ? null : chordMatcher(chord);
      const total = new Float64Array(frames + 1);
      for (let t = 0; t < frames; t++) {
        total[t + 1] = total[t] + (match ? match(treble[t], bass[t]) - average[t] : 0) * frameSeconds;
      }
      sums.set(id, total);
    }
    return sums.get(id);
  });
  return { frames, frameSeconds, events, sounding, totals, references, isFree, change: changeReward(treble, onsets, frameSeconds) };
}

function changeReward(treble, onsets, frameSeconds) {
  const reach = Math.max(1, Math.round(0.35 / frameSeconds));
  return Float64Array.from({ length: treble.length + 1 }, (_, t) => {
    const before = new Float64Array(12);
    const after = new Float64Array(12);
    for (let i = 1; i <= reach; i++) {
      for (let p = 0; p < 12; p++) {
        before[p] += treble[t - i]?.[p] ?? 0;
        after[p] += treble[t + i - 1]?.[p] ?? 0;
      }
    }
    const product = Math.hypot(...before) * Math.hypot(...after);
    const similarity = product ? before.reduce((sum, value, p) => sum + value * after[p], 0) / product : 1;
    return CHANGE_REWARD * (1 - similarity) + ONSET_REWARD * (onsets[t] ?? 0) * 0.5;
  });
}

function spanOptions(lengths, period, frameSeconds) {
  const cheapest = new Map();
  for (const [beats, baseCost] of lengths) {
    const expected = beats * period;
    const tolerance = 0.03 * expected + 0.09;
    const longest = Math.ceil((expected + 4 * tolerance) / frameSeconds);
    for (let length = Math.max(1, Math.floor((expected - 4 * tolerance) / frameSeconds)); length <= longest; length++) {
      const cost = baseCost + 0.125 * ((length * frameSeconds - expected) / tolerance) ** 2;
      if (cost < (cheapest.get(length) ?? Infinity)) cheapest.set(length, cost);
    }
  }
  return [...cheapest].sort(([a], [b]) => a - b);
}

function findPath({ frames, frameSeconds, events, totals, isFree, change }, period, { onlyScore }) {
  const count = events.length;
  const width = frames + 1;
  const starts = Array.from({ length: count }, () => new Float64Array(width).fill(-Infinity));
  const ends = Array.from({ length: count }, () => new Float64Array(width).fill(-Infinity));
  const lengths = onlyScore ? null : Array.from({ length: count }, () => new Uint16Array(width));
  const origins = onlyScore ? null : Array.from({ length: count }, () => new Int16Array(width).fill(-1));
  const unknownSpan = spanOptions(LIKELY_LENGTHS, period, frameSeconds);
  const spans = events.map(({ beats }) =>
    beats === null ? unknownSpan : spanOptions([[beats, 0]], period, frameSeconds),
  );
  const isSectionEnd = events.map((_, index) => index === count - 1 || events[index + 1].opensSection);
  const ownEnd = events.map((_, index) => isSectionEnd.indexOf(true, index));
  let bestScore = -Infinity;
  let bestEnd = null;
  for (let t = 0; t < width; t++) {
    let bestExit = -Infinity;
    let exitEvent = -1;
    for (let e = 0; e < count; e++) {
      const total = totals[e];
      let best = -Infinity;
      let bestLength = 0;
      for (const [length, cost] of spans[e]) {
        if (length > t) break;
        const begun = starts[e][t - length];
        if (begun === -Infinity) continue;
        const score = begun + total[t] - total[t - length] - cost;
        if (score > best) [best, bestLength] = [score, length];
      }
      ends[e][t] = best;
      if (lengths) lengths[e][t] = bestLength;
      if (best > bestExit && isSectionEnd[e]) [bestExit, exitEvent] = [best, e];
      if (best > bestScore && (isFree || e === count - 1)) [bestScore, bestEnd] = [best, [e, t]];
    }
    for (let e = 0; e < count; e++) {
      const canBegin = isFree ? events[e].opensSection : e === 0;
      let best = canBegin ? 0 : -Infinity;
      let origin = -1;
      if (e > 0 && ends[e - 1][t] > best) [best, origin] = [ends[e - 1][t], e - 1];
      if (isFree && events[e].opensSection && bestExit - JUMP_COST > best) {
        [best, origin] = [bestExit - JUMP_COST, exitEvent];
      }
      if (isFree && events[e].opensSection && ends[ownEnd[e]][t] - REPEAT_COST > best) {
        [best, origin] = [ends[ownEnd[e]][t] - REPEAT_COST, ownEnd[e]];
      }
      starts[e][t] = best + change[t];
      if (origins) origins[e][t] = origin;
    }
  }
  if (onlyScore) return bestScore;
  const path = [];
  for (let [e, t] = bestEnd; e >= 0; ) {
    const from = t - lengths[e][t];
    path.unshift({ index: e, from, to: t });
    e = origins[e][from];
    t = from;
  }
  return path;
}

function describe({ frameSeconds, events, sounding, references }, path) {
  const triadOf = ({ pitch, quality }) =>
    2 * pitch + (['minor', 'minor7', 'diminished'].includes(quality) ? 1 : 0);
  let covered = 0;
  let agreeing = 0;
  const placed = path.map(({ index, from, to }) => {
    const chord = sounding[index];
    let rank = 0;
    if (!chord.isSilence) {
      const heard = references.map((scores) => scores.subarray(from, to).reduce((a, b) => a + b, 0));
      const own = heard[triadOf(chord)];
      rank = heard.filter((value) => value > own).length;
      covered += to - from;
      if (rank === 0) agreeing += to - from;
    }
    return { chord, from: from * frameSeconds + WINDOW_LEAD_SECONDS, to: to * frameSeconds + WINDOW_LEAD_SECONDS, section: events[index].section, opensSection: events[index].opensSection, isDoubtful: rank > 2 };
  });
  return { placed, agreement: covered ? agreeing / covered : 0 };
}
