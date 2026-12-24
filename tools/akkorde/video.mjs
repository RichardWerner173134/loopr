import { spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync } from 'node:fs';
import { readdir, writeFile } from 'node:fs/promises';
import { extname } from 'node:path';
import { fileURLToPath } from 'node:url';

const RELEASE = 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/';
const PROGRAM_NAME = 'yt-dlp.exe';
const FOLDER = fileURLToPath(new URL('daten/', import.meta.url));
const PROGRAM = FOLDER + PROGRAM_NAME;
const AUDIO_EXTENSIONS = ['.m4a', '.webm', '.mp3', '.opus', '.ogg'];

export function videoId(text) {
  const id = /(?:[?&]v=|youtu\.be\/|embed\/|shorts\/|live\/|^)([\w-]{11})(?:[?&#/].*)?$/.exec(text.trim())?.[1];
  if (!id) throw new Error(`Kein YouTube-Video erkannt: ${text}`);
  return id;
}

export const videoPage = (id) => `https://www.youtube.com/watch?v=${id}`;

export async function audioOf(id) {
  const known = await findAudio(id);
  if (known) return known;
  await fetchProgramOnce();
  console.log('Lade den Ton …');
  if (!(await download(id))) {
    console.log('Aktualisiere yt-dlp und versuche es noch einmal …');
    await run(['--update']);
    if (!(await download(id))) throw new Error('Der Ton dieses Videos ließ sich nicht laden.');
  }
  const loaded = await findAudio(id);
  if (!loaded) throw new Error('Der Ton dieses Videos hat ein unbekanntes Format.');
  return loaded;
}

async function findAudio(id) {
  const name = (await readdir(FOLDER)).find((file) => AUDIO_EXTENSIONS.some((extension) => file === id + extension));
  return name && FOLDER + name;
}

const download = (id) =>
  run([
    '--no-playlist',
    '--js-runtimes', `node:${process.execPath}`,
    '--format', 'bestaudio[ext=m4a]/bestaudio',
    '--output', `${FOLDER}%(id)s.%(ext)s`,
    videoPage(id),
  ]);

function run(options) {
  return new Promise((resolve, reject) => {
    spawn(PROGRAM, ['--ignore-config', '--quiet', '--no-warnings', ...options], { stdio: ['ignore', 'ignore', 'inherit'] })
      .on('error', reject)
      .on('exit', (code) => resolve(code === 0));
  });
}

async function fetchProgramOnce() {
  if (existsSync(PROGRAM)) return;
  console.log('Lade yt-dlp einmalig von GitHub …');
  const [program, checksums] = await Promise.all([fetchRelease(PROGRAM_NAME), fetchRelease('SHA2-256SUMS')]);
  const expected = checksums
    .toString()
    .split(/\r?\n/)
    .map((line) => line.split(/\s+/))
    .find(([, name]) => name === PROGRAM_NAME)?.[0];
  if (createHash('sha256').update(program).digest('hex') !== expected) {
    throw new Error('yt-dlp kam beschädigt oder verändert an.');
  }
  await writeFile(PROGRAM, program);
}

async function fetchRelease(name) {
  const response = await fetch(RELEASE + name);
  if (!response.ok) throw new Error(`yt-dlp nicht erreichbar (${response.status}).`);
  return Buffer.from(await response.arrayBuffer());
}
