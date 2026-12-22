import { chooseProvider } from '../lib/generate.js';
import { json } from '../lib/http.js';

/** Says whether a key is set, never what it is. */
export function GET(request) {
  return json(request, 200, { ok: true, aiReady: Boolean(chooseProvider()) });
}
