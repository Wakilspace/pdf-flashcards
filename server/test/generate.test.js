import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { after, before, beforeEach, test } from 'node:test';

const KEY = 'sk-ant-test-key-that-must-never-leak';
const deck = {
  title: 'Cell Energy',
  cards: Array.from({ length: 6 }, (_, i) => ({
    term: `Term ${i}`,
    definition: `Definition ${i}`,
    difficulty: 'easy',
  })),
};

let fake; // stands in for the Claude and Gemini APIs
let sent; // the last request the fake received
let answer; // what the fake replies with
let models; // the Gemini models asked, in order
let busy; // Gemini models that reply 503
let POST;
let GET;
let ip = 0;
let alerts; // what the fake ntfy received
let alertStatus;

before(async () => {
  fake = createServer(async (req, res) => {
    let body = '';
    for await (const chunk of req) body += chunk;
    if (req.url === '/ntfy') {
      alerts.push(JSON.parse(body));
      return res.writeHead(alertStatus).end();
    }
    sent = { url: req.url, headers: req.headers, body: JSON.parse(body) };
    const model = req.url.match(/models\/([^:]+):/)?.[1];
    if (model) models.push(model);
    const reply = busy.includes(model) ? { status: 503, body: { error: { code: 503 } } } : answer;
    res.writeHead(reply.status, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(reply.body));
  });
  await new Promise((resolve) => fake.listen(0, '127.0.0.1', resolve));
  process.env.ANTHROPIC_BASE_URL = `http://127.0.0.1:${fake.address().port}`;
  process.env.GOOGLE_GEMINI_BASE_URL = process.env.ANTHROPIC_BASE_URL;
  process.env.NTFY_URL = `${process.env.ANTHROPIC_BASE_URL}/ntfy`;
  ({ POST } = await import('../api/generate.js'));
  ({ GET } = await import('../api/health.js'));
});
after(() => fake.close());
beforeEach(() => {
  process.env.ANTHROPIC_API_KEY = KEY;
  delete process.env.GEMINI_API_KEY;
  for (const name of ['GEMINI_MODEL', 'ACCESS_CODE', 'NTFY_TOPIC', 'VERCEL']) delete process.env[name];
  alerts = [];
  alertStatus = 200;
  sent = undefined;
  models = [];
  busy = [];
  answer = message(JSON.stringify(deck));
});

function message(text, stop_reason = 'end_turn') {
  return {
    status: 200,
    body: {
      id: 'msg_1',
      type: 'message',
      role: 'assistant',
      model: 'claude-opus-5-6',
      content: text ? [{ type: 'text', text }] : [],
      stop_reason,
      stop_sequence: null,
      usage: { input_tokens: 1, output_tokens: 1 },
    },
  };
}

function post(type, body, { count = 5, from = `test-${ip++}`, code } = {}) {
  return POST(
    new Request(`http://localhost/api/generate?count=${count}`, {
      method: 'POST',
      headers: { 'Content-Type': type, 'x-real-ip': from, ...(code && { 'x-access-code': code }) },
      body,
    }),
  );
}
const notes = 'Cellular respiration turns glucose and oxygen into ATP, water and carbon dioxide. '.repeat(3);
const postNotes = (options) => post('application/json', JSON.stringify({ notes }), options);

/** A tiny valid PDF with one line of text per page. */
function makePdf(lines) {
  const kids = lines.map((_, i) => `${4 + i * 2} 0 R`).join(' ');
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    `<< /Type /Pages /Kids [${kids}] /Count ${lines.length} >>`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  lines.forEach((line, i) => {
    const stream = line ? `BT /F1 12 Tf 20 100 Td (${line}) Tj ET` : '';
    objects.push(
      `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 2000 200] /Resources << /Font << /F1 3 0 R >> >> /Contents ${5 + i * 2} 0 R >>`,
      `<< /Length ${stream.length} >>\nstream\n${stream}\nendstream`,
    );
  });
  let pdf = '%PDF-1.4\n';
  const offsets = objects.map((object, i) => {
    const at = pdf.length;
    pdf += `${i + 1} 0 obj\n${object}\nendobj\n`;
    return at;
  });
  const xref = pdf.length;
  pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (const at of offsets) pdf += `${String(at).padStart(10, '0')} 00000 n \n`;
  return Buffer.from(
    `${pdf}trailer << /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF`,
  );
}

test('turns notes into a deck, capped at the count asked for', async () => {
  const response = await postNotes();
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.title, 'Cell Energy');
  assert.equal(body.cards.length, 5);
  assert.equal(sent.headers.authorization, `Bearer ${KEY}`);
  assert.equal(sent.body.output_config.format.type, 'json_schema');
  assert.match(sent.body.messages[0].content[0].text, /Cellular respiration/);
});

test('sends the text of a normal PDF', async () => {
  const response = await post('application/pdf', makePdf([notes.trim()]));
  assert.equal(response.status, 200);
  assert.equal(sent.body.messages[0].content[0].type, 'text');
  assert.match(sent.body.messages[0].content[0].text, /turns glucose/);
});

test('sends a scanned PDF as a document, byte for byte', async () => {
  const scan = makePdf(['', '']);
  assert.equal((await post('application/pdf', scan)).status, 200);
  const [block] = sent.body.messages[0].content;
  assert.equal(block.type, 'document');
  assert.equal(block.source.data, scan.toString('base64'));
});

test('refuses bad input without calling Claude', async () => {
  assert.equal((await post('application/pdf', 'not a pdf')).status, 400);
  assert.equal((await post('application/pdf', '%PDF-1.4 broken')).status, 400);
  assert.equal((await post('application/pdf', Buffer.alloc(4 * 1024 * 1024 + 1))).status, 413);
  assert.equal((await post('application/pdf', makePdf(Array(21).fill('')))).status, 413);
  assert.equal((await post('application/json', '{"notes":"short"}')).status, 400);
  assert.equal((await post('application/json', 'nonsense')).status, 400);
  assert.equal((await post('application/json', JSON.stringify({ notes: 'a'.repeat(120_001) }))).status, 413);
  assert.equal((await post('text/plain', notes)).status, 415);
  assert.equal(sent, undefined);
});

test('explains refusals, cut-off replies and empty decks', async () => {
  answer = message('', 'refusal');
  assert.equal((await postNotes()).status, 422);
  answer = message('{"title":"x","ca', 'max_tokens');
  const cutOff = await postNotes();
  assert.equal(cutOff.status, 502);
  assert.match((await cutOff.json()).error, /didn't come out right/);
  answer = message('{"title":"x","cards":[]}');
  assert.equal((await postNotes()).status, 422);
});

test('never repeats the key or the upstream error', async () => {
  answer = {
    status: 401,
    body: { type: 'error', error: { type: 'authentication_error', message: `bad key ${KEY}` } },
  };
  const response = await postNotes();
  const text = (await response.text()) + JSON.stringify([...response.headers]);
  assert.equal(response.status, 503);
  assert.ok(!text.includes(KEY));
  assert.match(text, /key was rejected/);
});

test('says so when no key is set', async () => {
  delete process.env.ANTHROPIC_API_KEY;
  assert.equal((await postNotes()).status, 503);
  const health = await GET(new Request('http://localhost/api/health')).json();
  assert.deepEqual(health, { ok: true, aiReady: false });
});

test('slows down one visitor without blocking others', async () => {
  for (let i = 0; i < 8; i++) assert.equal((await postNotes({ from: 'busy' })).status, 200);
  assert.equal((await postNotes({ from: 'busy' })).status, 429);
  assert.equal((await postNotes({ from: 'other' })).status, 200);
});

test('allows other origins only on localhost', () => {
  const ask = (origin) =>
    GET(new Request('http://localhost/api/health', { headers: { origin } })).headers.get(
      'access-control-allow-origin',
    );
  assert.equal(ask('http://localhost:5555'), 'http://localhost:5555');
  assert.equal(ask('https://evil.example'), null);
  assert.equal(ask('http://localhost.evil.example'), null);
});

function useGemini() {
  delete process.env.ANTHROPIC_API_KEY;
  process.env.GEMINI_API_KEY = KEY;
}
const geminiReply = (text, finishReason = 'STOP') => ({
  status: 200,
  body: { candidates: [{ content: { role: 'model', parts: [{ text }] }, finishReason }] },
});

test('uses Gemini when only its key is set', async () => {
  useGemini();
  answer = geminiReply(JSON.stringify(deck));
  const response = await postNotes();
  assert.equal(response.status, 200);
  assert.equal((await response.json()).cards.length, 5);
  assert.deepEqual(models, ['gemini-3.8-flash']);
  assert.equal(sent.headers['x-goog-api-key'], KEY);
  assert.equal(sent.body.generationConfig.responseJsonSchema.type, 'object');

  const scan = makePdf(['']);
  assert.equal((await post('application/pdf', scan)).status, 200);
  assert.equal(sent.body.contents[0].parts[0].inlineData.data, scan.toString('base64'));
});

test('explains Gemini problems without repeating the key', async () => {
  useGemini();
  const failure = (status, message) => ({ status, body: { error: { code: status, message } } });
  const cases = [
    [geminiReply('{"title":"x","ca', 'MAX_TOKENS'), 502, /didn't come out right/],
    [geminiReply('{"title":"x"}'), 502, /didn't come out right/],
    [geminiReply('', 'SAFETY'), 422, /different notes/],
    [failure(400, `API_KEY_INVALID ${KEY}`), 503, /key was rejected/],
    [failure(429, 'quota'), 429, /free limit/],
  ];
  for (const [reply, status, message] of cases) {
    answer = reply;
    const response = await postNotes();
    const text = await response.text();
    assert.equal(response.status, status, text);
    assert.match(text, message);
    assert.ok(!text.includes(KEY));
  }
});

test('tries the backup Gemini model when the first is busy', async () => {
  useGemini();
  answer = geminiReply(JSON.stringify(deck));
  busy = ['gemini-3.8-flash'];
  assert.equal((await postNotes()).status, 200);
  assert.deepEqual(models, ['gemini-3.8-flash', 'gemini-3.5-flash-lite']);

  busy.push('gemini-3.5-flash-lite');
  models = [];
  const response = await postNotes();
  assert.equal(response.status, 502);
  assert.match((await response.json()).error, /busy/);
  assert.deepEqual(models, ['gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.5-flash-lite']);

  // A rejected key fails everywhere, so it is not tried twice.
  models = [];
  busy = [];
  answer = { status: 400, body: { error: { code: 400, message: 'API_KEY_INVALID' } } };
  assert.equal((await postNotes()).status, 503);
  assert.deepEqual(models, ['gemini-3.8-flash']);
});

test('needs the right access code when one is set', async () => {
  process.env.ACCESS_CODE = 'ABCDE-23456';
  const missing = await postNotes();
  assert.equal(missing.status, 401);
  assert.match((await missing.json()).error, /needs an access code/);
  const wrong = await postNotes({ code: 'ABCDE-23457' });
  assert.equal(wrong.status, 401);
  const reply = await wrong.text();
  assert.match(reply, /isn't right/);
  assert.ok(!reply.includes('23456'));
  assert.equal(sent, undefined);

  assert.equal((await postNotes({ code: 'ABCDE-23456' })).status, 200);
  assert.equal((await postNotes({ code: ' abcde23456 ' })).status, 200);
});

test('checks the code before reading what was sent', async () => {
  process.env.ACCESS_CODE = 'ABCDE-23456';
  const request = new Request('http://localhost/api/generate', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ notes }),
  });
  assert.equal((await POST(request)).status, 401);
  assert.equal(request.bodyUsed, false);
});

test('stops one visitor guessing codes', async () => {
  process.env.ACCESS_CODE = 'ABCDE-23456';
  for (let i = 0; i < 5; i++) {
    assert.equal((await postNotes({ from: 'guesser', code: `NO${i}` })).status, 401);
  }
  assert.equal((await postNotes({ from: 'guesser', code: 'ABCDE-23456' })).status, 429);
  assert.equal((await postNotes({ from: 'friend', code: 'ABCDE-23456' })).status, 200);
});

test('stays closed online when no code is set', async () => {
  process.env.VERCEL = '1';
  for (const value of [undefined, '', ' - ']) {
    if (value !== undefined) process.env.ACCESS_CODE = value;
    const response = await postNotes({ code: 'anything' });
    assert.equal(response.status, 503);
    assert.match((await response.json()).error, /switched off/);
  }
  assert.equal(sent, undefined);
});

test('alerts the owner without giving anything private away', async () => {
  Object.assign(process.env, { ACCESS_CODE: 'ABCDE-23456', NTFY_TOPIC: 'secret-topic', VERCEL: '1' });
  await postNotes({ code: 'WRONG' });
  assert.deepEqual(alerts, []);

  await postNotes({ code: 'ABCDE-23456', count: 7, from: '203.0.113.9' });
  await post('application/pdf', makePdf([notes.trim()]), { code: 'ABCDE-23456' });
  assert.deepEqual(alerts, [
    {
      topic: 'secret-topic',
      title: 'PDF Flashcards',
      message: 'Someone is making a deck of up to 7 cards from notes.',
    },
    {
      topic: 'secret-topic',
      title: 'PDF Flashcards',
      message: 'Someone is making a deck of up to 5 cards from a PDF.',
    },
  ]);
});

test('makes the deck even if the alert fails, and sends none from a PC', async () => {
  Object.assign(process.env, { ACCESS_CODE: 'ABCDE-23456', NTFY_TOPIC: 'secret-topic', VERCEL: '1' });
  alertStatus = 429;
  assert.equal((await postNotes({ code: 'ABCDE-23456' })).status, 200);
  const url = process.env.NTFY_URL;
  process.env.NTFY_URL = 'http://127.0.0.1:1';
  assert.equal((await postNotes({ code: 'ABCDE-23456' })).status, 200);
  process.env.NTFY_URL = url;

  alerts = [];
  delete process.env.VERCEL;
  assert.equal((await postNotes({ code: 'ABCDE-23456' })).status, 200);
  assert.deepEqual(alerts, []);
});
