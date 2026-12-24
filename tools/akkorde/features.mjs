import { SAMPLE_RATE } from './audio.mjs';

const WINDOW = 4096;
export const HOP = 512;
export const FRAME_SECONDS = HOP / SAMPLE_RATE;
const LOWEST_NOTE = 28;
const HIGHEST_NOTE = 96;
const NOTE_COUNT = HIGHEST_NOTE - LOWEST_NOTE + 1;
const BASS_LIMIT = 52;
const TREBLE_START = 48;

export function analyse(samples) {
  const spectra = magnitudes(samples);
  const tuning = estimateTuning(spectra);
  const notes = spectra.map(noteFilter(tuning));
  return {
    tuning,
    treble: notes.map((frame) => foldToPitches(frame, TREBLE_START, HIGHEST_NOTE)),
    bass: notes.map((frame) => foldToPitches(frame, LOWEST_NOTE, BASS_LIMIT)),
    onsets: onsetStrength(notes),
  };
}

function magnitudes(samples) {
  const transform = createTransform(WINDOW);
  const hann = Float64Array.from(
    { length: WINDOW },
    (_, i) => 0.5 - 0.5 * Math.cos((2 * Math.PI * i) / WINDOW),
  );
  const frames = [];
  for (let center = 0; center < samples.length; center += HOP) {
    const real = new Float64Array(WINDOW);
    const imaginary = new Float64Array(WINDOW);
    for (let i = 0; i < WINDOW; i++) {
      real[i] = (samples[center - WINDOW / 2 + i] ?? 0) * hann[i];
    }
    transform(real, imaginary);
    frames.push(Float32Array.from({ length: WINDOW / 2 }, (_, i) => Math.hypot(real[i], imaginary[i])));
  }
  return frames;
}

function createTransform(size) {
  const bits = Math.log2(size);
  const reversed = Uint32Array.from({ length: size }, (_, i) => {
    let result = 0;
    for (let bit = 0; bit < bits; bit++) result |= ((i >> bit) & 1) << (bits - 1 - bit);
    return result;
  });
  const cosines = Float64Array.from({ length: size / 2 }, (_, i) => Math.cos((2 * Math.PI * i) / size));
  const sines = Float64Array.from({ length: size / 2 }, (_, i) => -Math.sin((2 * Math.PI * i) / size));
  return (real, imaginary) => {
    for (let i = 0; i < size; i++) {
      const j = reversed[i];
      if (j <= i) continue;
      [real[i], real[j]] = [real[j], real[i]];
      [imaginary[i], imaginary[j]] = [imaginary[j], imaginary[i]];
    }
    for (let half = 1; half < size; half *= 2) {
      const step = size / (2 * half);
      for (let start = 0; start < size; start += 2 * half) {
        for (let k = 0; k < half; k++) {
          const a = start + k;
          const b = a + half;
          const c = cosines[k * step];
          const s = sines[k * step];
          const re = real[b] * c - imaginary[b] * s;
          const im = real[b] * s + imaginary[b] * c;
          real[b] = real[a] - re;
          imaginary[b] = imaginary[a] - im;
          real[a] += re;
          imaginary[a] += im;
        }
      }
    }
  };
}

const noteOfBin = (bin) => 69 + 12 * Math.log2((bin * SAMPLE_RATE) / WINDOW / 440);

function estimateTuning(spectra) {
  let x = 0;
  let y = 0;
  for (let t = 0; t < spectra.length; t += 4) {
    const spectrum = spectra[t];
    for (let bin = 60; bin < 700; bin++) {
      const [left, peak, right] = [spectrum[bin - 1], spectrum[bin], spectrum[bin + 1]];
      if (peak <= left || peak < right) continue;
      const refined = bin + (0.5 * (left - right)) / (left - 2 * peak + right || 1);
      const angle = 2 * Math.PI * noteOfBin(refined);
      x += peak * Math.cos(angle);
      y += peak * Math.sin(angle);
    }
  }
  return Math.atan2(y, x) / (2 * Math.PI);
}

function noteFilter(tuning) {
  const weights = Array.from({ length: NOTE_COUNT }, (_, index) => {
    const note = LOWEST_NOTE + index + tuning;
    const center = ((440 * 2 ** ((note - 69) / 12)) * WINDOW) / SAMPLE_RATE;
    const reach = Math.max(1.2, center * (2 ** (0.5 / 12) - 1));
    const bins = [];
    for (let bin = Math.max(1, Math.ceil(center - reach)); bin <= center + reach; bin++) {
      bins.push([bin, 1 - Math.abs(bin - center) / (reach + 0.01)]);
    }
    return bins;
  });
  return (spectrum) =>
    Float32Array.from(weights, (bins) => {
      let sum = 0;
      for (const [bin, weight] of bins) sum += spectrum[bin] * weight;
      return Math.log1p(sum);
    });
}

function foldToPitches(notes, from, to) {
  const pitches = new Float32Array(12);
  for (let note = from; note <= to; note++) {
    const index = note - LOWEST_NOTE;
    const low = Math.max(0, index - 6);
    const high = Math.min(NOTE_COUNT - 1, index + 6);
    let surrounding = 0;
    for (let i = low; i <= high; i++) surrounding += notes[i];
    const prominence = notes[index] - surrounding / (high - low + 1);
    if (prominence > 0) pitches[note % 12] += prominence;
  }
  const length = Math.hypot(...pitches);
  return length > 0.05 ? pitches.map((value) => value / length) : new Float32Array(12);
}

function onsetStrength(notes) {
  const raw = notes.map((frame, t) => {
    const before = notes[t - 2];
    if (!before) return 0;
    let rise = 0;
    for (let i = 0; i < NOTE_COUNT; i++) rise += Math.max(0, frame[i] - before[i]);
    return rise;
  });
  const reach = 10;
  return raw.map((value, t) => {
    const nearby = raw.slice(Math.max(0, t - reach), t + reach + 1);
    const mean = nearby.reduce((a, b) => a + b, 0) / nearby.length;
    const highest = Math.max(...nearby);
    return highest > mean ? Math.max(0, (value - mean) / (highest - mean)) : 0;
  });
}
