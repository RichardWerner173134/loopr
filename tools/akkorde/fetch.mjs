import { setTimeout } from 'node:timers/promises';

const HEADERS = { 'User-Agent': 'chord-sheet-lookup/0.1', Accept: 'application/json' };
const ATTEMPTS = 4;
const LONGEST_WAIT_SECONDS = 90;

export async function fetchJson(url, { ifMissing } = {}) {
  for (let attempt = 1; ; attempt++) {
    const response = await fetch(url, { headers: HEADERS });
    if (response.ok) return response.json();
    if (response.status === 404 && ifMissing) return ifMissing;
    const isTemporary = response.status === 429 || response.status >= 500;
    const waitSeconds = Number(response.headers.get('retry-after')) || attempt * 2;
    if (!isTemporary || attempt === ATTEMPTS || waitSeconds > LONGEST_WAIT_SECONDS) {
      const advice = isTemporary ? ' Bitte später noch einmal versuchen.' : ' Stimmt der Link?';
      throw new Error(`${new URL(url).hostname} antwortet nicht (${response.status}).${advice}`);
    }
    if (waitSeconds > 10) console.log(`${new URL(url).hostname} ist ausgelastet, warte ${waitSeconds} Sekunden …`);
    await setTimeout(waitSeconds * 1000);
  }
}
