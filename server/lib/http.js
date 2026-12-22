// The deployed app and API share one address, so browsers need no CORS there.
// During development Flutter runs on another localhost port, so allow only that.
const LOCAL = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

export function corsHeaders(request) {
  const origin = request.headers.get('origin') ?? '';
  if (!LOCAL.test(origin)) return {};
  return {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, X-Access-Code',
    Vary: 'Origin',
  };
}

export function json(request, status, body) {
  return Response.json(body, {
    status,
    headers: { 'Cache-Control': 'no-store', ...corsHeaders(request) },
  });
}

const WINDOW_MS = 10 * 60 * 1000;

/**
 * Counts how often each visitor did something in the last 10 minutes. Memory is
 * per server instance, so this is a light brake and not a guarantee.
 */
export function createLimit(max) {
  const hits = new Map();
  const recent = (key) => (hits.get(key) ?? []).filter((time) => Date.now() - time < WINDOW_MS);
  return {
    reached: (key) => recent(key).length >= max,
    add(key) {
      for (const [old, times] of hits) {
        if (Date.now() - times.at(-1) > WINDOW_MS) hits.delete(old);
      }
      hits.set(key, [...recent(key), Date.now()]);
    },
  };
}

export const visitor = (request) => request.headers.get('x-real-ip') ?? 'local';
