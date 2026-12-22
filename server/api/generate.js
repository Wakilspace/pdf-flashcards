import { checkAccess } from '../lib/access.js';
import { sendAlert } from '../lib/alert.js';
import { UserError } from '../lib/errors.js';
import { MAX_CARDS, MIN_CARDS, chooseProvider, generateDeck } from '../lib/generate.js';
import { corsHeaders, createLimit, json, visitor } from '../lib/http.js';
import { fromNotes, fromPdf } from '../lib/source.js';

const decks = createLimit(8);

export function OPTIONS(request) {
  return new Response(null, { status: 204, headers: corsHeaders(request) });
}

/**
 * POST /api/generate?count=10
 * Header: x-access-code, if the server has one set.
 * Body: a PDF (Content-Type: application/pdf) or JSON {"notes": "..."}.
 * Reply: {"title": "...", "cards": [{"term", "definition", "difficulty"}]}
 */
export async function POST(request) {
  const provider = chooseProvider();
  let alert;
  try {
    checkAccess(request);
    if (!provider) {
      throw new UserError(503, "AI isn't set up yet: the server needs a Gemini or Claude API key.");
    }
    const source = await readSource(request);
    const from = visitor(request);
    if (decks.reached(from)) {
      throw new UserError(429, 'That is a lot of decks. Take a short break and try again.');
    }
    decks.add(from);
    const count = readCount(request);
    alert = sendAlert({ count, isPdf: isPdf(request) });
    return json(request, 200, await generateDeck(source, count, provider));
  } catch (error) {
    const { status, message } = error instanceof UserError ? error : provider.describeError(error);
    // Log the kind of failure only: error objects can carry request details.
    if (status >= 500) console.error('generate failed:', error?.name, error?.status ?? '');
    return json(request, status, { error: message });
  } finally {
    // Vercel may stop the function once it has replied.
    await alert;
  }
}

const contentType = (request) => request.headers.get('content-type') ?? '';
const isPdf = (request) => contentType(request).startsWith('application/pdf');

function readCount(request) {
  const count = Number.parseInt(new URL(request.url).searchParams.get('count') ?? '', 10);
  return Number.isNaN(count) ? 10 : Math.min(MAX_CARDS, Math.max(MIN_CARDS, count));
}

async function readSource(request) {
  if (isPdf(request)) {
    return fromPdf(new Uint8Array(await request.arrayBuffer()));
  }
  if (contentType(request).startsWith('application/json')) {
    const body = await request.json().catch(() => null);
    return fromNotes(body?.notes);
  }
  throw new UserError(415, 'Send a PDF or some notes.');
}
