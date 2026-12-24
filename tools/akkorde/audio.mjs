import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, rmSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export const SAMPLE_RATE = 11025;
const DECODE_TIMEOUT_MS = 60000;

const BROWSERS = [process.env.ProgramFiles, process.env['ProgramFiles(x86)']]
  .filter(Boolean)
  .flatMap((folder) =>
    ['Google/Chrome/Application/chrome.exe', 'Microsoft/Edge/Application/msedge.exe'].map(
      (program) => join(folder, program),
    ),
  );

const page = `<script>
(async () => {
  try {
    const encoded = await (await fetch('audio')).arrayBuffer();
    const decoded = await new OfflineAudioContext(1, 1, ${SAMPLE_RATE}).decodeAudioData(encoded);
    const mono = new Float32Array(decoded.length);
    for (let c = 0; c < decoded.numberOfChannels; c++) {
      const channel = decoded.getChannelData(c);
      for (let i = 0; i < mono.length; i++) mono[i] += channel[i] / decoded.numberOfChannels;
    }
    await fetch('samples', { method: 'POST', body: mono });
  } catch (error) {
    await fetch('failure', { method: 'POST', body: String(error) });
  }
})();
</script>`;

export async function decodeAudio(path) {
  const encoded = await readFile(path);
  const browser = BROWSERS.find(existsSync);
  if (!browser) throw new Error('Zum Einlesen der Audiodatei wird Chrome oder Edge gebraucht.');
  const profile = mkdtempSync(join(tmpdir(), 'loopr-audio-'));
  const received = Promise.withResolvers();
  const server = createServer(async (request, response) => {
    if (request.method === 'GET') {
      response.end(request.url === '/audio' ? encoded : page);
      return;
    }
    const chunks = [];
    for await (const chunk of request) chunks.push(chunk);
    response.end();
    const body = Buffer.concat(chunks);
    if (request.url === '/samples') {
      received.resolve(new Float32Array(new Uint8Array(body).buffer));
    } else {
      received.reject(new Error(`Audiodatei nicht lesbar: ${body}`));
    }
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const child = spawn(
    browser,
    [
      '--headless=new',
      '--no-first-run',
      `--user-data-dir=${profile}`,
      `http://127.0.0.1:${server.address().port}/`,
    ],
    { stdio: 'ignore' },
  );
  child.on('error', received.reject);
  const exited = new Promise((resolve) => child.on('exit', resolve));
  const timer = setTimeout(
    () => received.reject(new Error('Das Einlesen der Audiodatei hat zu lange gedauert.')),
    DECODE_TIMEOUT_MS,
  );
  try {
    return await received.promise;
  } finally {
    clearTimeout(timer);
    child.kill();
    await exited;
    server.closeAllConnections();
    server.close();
    rmSync(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 200 });
  }
}
