import { execFile } from 'node:child_process';
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { promisify } from 'node:util';

const run = promisify(execFile);
const WIDTH = 412;
const HEIGHT = 915;
const CATEGORIES = {
  clarity: 'Verständlich',
  playability: 'Mit Instrument',
  timeline: 'Timeline',
  space: 'Platz',
  look: 'Aussehen',
};

const [command, target] = process.argv.slice(2);
const commands = { shots: takeShots, overview: writeOverview };
if (!commands[command] || !target) {
  console.error('Aufruf: node design.mjs shots <lauf-ordner> | overview <design-ordner>');
  process.exit(1);
}
await commands[command](resolve(target));

function findBrowser() {
  const roots = [process.env.ProgramFiles, process.env['ProgramFiles(x86)'], process.env.LOCALAPPDATA];
  const programs = ['Google/Chrome/Application/chrome.exe', 'Microsoft/Edge/Application/msedge.exe'];
  const candidates = roots.filter(Boolean).flatMap((root) => programs.map((program) => join(root, program)));
  const browser = candidates.find(existsSync);
  if (!browser) throw new Error('Weder Chrome noch Edge gefunden.');
  return browser;
}

async function takeShots(folder) {
  const pages = readdirSync(folder).filter((name) => name.endsWith('.html'));
  if (!pages.length) throw new Error(`Keine HTML-Dateien in ${folder}`);
  const browser = findBrowser();
  await Promise.all(pages.map((page) => takeShot(browser, join(folder, page))));
}

async function takeShot(browser, page) {
  const image = page.replace(/\.html$/, '.png');
  const profile = mkdtempSync(join(tmpdir(), 'loopr-design-'));
  try {
    await run(browser, [
      '--headless=new',
      '--disable-gpu',
      '--no-first-run',
      '--hide-scrollbars',
      '--force-device-scale-factor=2',
      `--user-data-dir=${profile}`,
      `--window-size=${WIDTH},${HEIGHT}`,
      `--screenshot=${image}`,
      pathToFileURL(page).href,
    ], { timeout: 40000 });
  } finally {
    rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  }
  const { width, height } = readPngSize(image);
  console.log(`${image} ${width}x${height}`);
}

function readPngSize(image) {
  const header = readFileSync(image).subarray(16, 24);
  return { width: header.readUInt32BE(0), height: header.readUInt32BE(4) };
}

function writeOverview(folder) {
  const runs = readdirSync(folder)
    .filter((name) => /^run-\d+$/.test(name) && statSync(join(folder, name)).isDirectory())
    .sort((a, b) => Number(a.slice(4)) - Number(b.slice(4)))
    .map((name) => readRun(folder, name));
  const best = Math.max(...runs.map((entry) => entry.average ?? 0));
  const page = `<!doctype html><html lang="de"><meta charset="utf-8"><title>${escape(basename(folder))}</title>
<style>
body{margin:32px;background:#17130c;color:#ece1d0;font:16px/1.5 system-ui}
section{margin:0 0 40px;padding:24px;background:#221d15;border-radius:16px;border:2px solid transparent}
section.best{border-color:#e8c16c}h1,h2{margin:0 0 16px}
.images{display:flex;gap:16px;flex-wrap:wrap}.images img{width:260px;border-radius:12px}
table{margin:16px 0;border-collapse:collapse}td{padding:4px 16px 4px 0;vertical-align:top}
.score{color:#e8c16c;font-weight:700;text-align:right}
</style><h1>${escape(basename(folder))}</h1>${runs.map((entry) => renderRun(entry, best)).join('')}</html>`;
  const file = join(folder, 'overview.html');
  writeFileSync(file, page);
  console.log(file);
  for (const { name, average } of runs) console.log(`${name}: ${average?.toFixed(1) ?? 'ohne Punkte'}`);
}

function readRun(folder, name) {
  const path = join(folder, name);
  const images = readdirSync(path).filter((file) => file.endsWith('.png')).sort();
  const ratingFile = join(path, 'rating.json');
  if (!existsSync(ratingFile)) return { name, images };
  const rating = JSON.parse(readFileSync(ratingFile, 'utf8'));
  const scores = Object.keys(CATEGORIES).map((key) => rating.scores[key]);
  if (scores.some((score) => typeof score !== 'number')) throw new Error(`Punkte fehlen in ${ratingFile}`);
  return { name, images, rating, average: scores.reduce((sum, score) => sum + score, 0) / scores.length };
}

function renderRun({ name, images, rating, average }, best) {
  const pictures = images.map((image) => `<a href="${name}/${image}"><img src="${name}/${image}" alt="${escape(image)}"></a>`).join('');
  const isBest = average !== undefined && average === best;
  return `<section class="${isBest ? 'best' : ''}"><h2>${name}${average === undefined ? '' : ` · ${average.toFixed(1)}`}${isBest ? ' · beste Punkte' : ''}</h2>
<div class="images">${pictures}</div>${rating ? renderRating(rating) : ''}</section>`;
}

function renderRating({ scores, reasons = {}, problems = [] }) {
  const rows = Object.entries(CATEGORIES)
    .map(([key, label]) => `<tr><td>${label}</td><td class="score">${scores[key]}</td><td>${escape(reasons[key] ?? '')}</td></tr>`)
    .join('');
  return `<table>${rows}</table><ul>${problems.map((problem) => `<li>${escape(problem)}</li>`).join('')}</ul>`;
}

function escape(text) {
  return String(text).replace(/[&<>"]/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[char]);
}
