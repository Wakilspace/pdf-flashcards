// Runs the API, and the built web app if there is one, at http://localhost:3000.
// It calls the same handlers Vercel does, so no Vercel login is needed.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as generate from '../api/generate.js';
import * as health from '../api/health.js';
import { chooseProvider } from '../lib/generate.js';

const routes = { '/api/generate': generate, '/api/health': health };
const publicDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../public');
const port = Number(process.env.PORT) || 3000;
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
};

async function handle(request) {
  const { pathname } = new URL(request.url);
  const route = routes[pathname];
  if (route) {
    return route[request.method]?.(request) ?? new Response('Method not allowed', { status: 405 });
  }
  const file = path.join(publicDir, pathname === '/' ? 'index.html' : decodeURIComponent(pathname));
  if (!file.startsWith(publicDir + path.sep)) return new Response('Not found', { status: 404 });
  try {
    const type = types[path.extname(file)] ?? 'application/octet-stream';
    return new Response(await readFile(file), { headers: { 'Content-Type': type } });
  } catch {
    return new Response('Not found', { status: 404 });
  }
}

const server = createServer(async (req, res) => {
  try {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    const response = await handle(
      new Request(new URL(req.url, `http://localhost:${port}`), {
        method: req.method,
        headers: req.headers,
        body: chunks.length ? Buffer.concat(chunks) : undefined,
      }),
    );
    res.writeHead(response.status, Object.fromEntries(response.headers));
    res.end(Buffer.from(await response.arrayBuffer()));
  } catch (error) {
    console.error(error);
    if (!res.headersSent) res.writeHead(500);
    res.end();
  }
});

// Listen on this computer only, so nobody else on the Wi-Fi can use the key.
server.listen(port, 'localhost', () => {
  console.log(`Ready at http://localhost:${port}`);
  if (!chooseProvider()) {
    console.log('No AI key yet: add one to .env.local to make new decks.');
  }
});
