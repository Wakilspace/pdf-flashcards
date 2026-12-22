// Looks for your AI keys, access code and alert topic in everything the browser can download.
//   npm run leak-scan                       checks the built app in public/
//   npm run leak-scan -- https://my.app     also checks live replies
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const publicDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../public');
const { ANTHROPIC_API_KEY, GEMINI_API_KEY, ACCESS_CODE, NTFY_TOPIC } = process.env;
const keys = [ANTHROPIC_API_KEY, GEMINI_API_KEY, ACCESS_CODE, NTFY_TOPIC].filter(Boolean);
const leaks = [];
let checked = 0;

function check(name, content) {
  checked++;
  const text = content.toString('latin1');
  if (keys.some((key) => text.includes(key)) || /sk-ant-[\w-]{20,}|AIza[\w-]{35}/.test(text)) leaks.push(name);
}

const built = await readdir(publicDir, { recursive: true, withFileTypes: true }).catch(() => []);
for (const entry of built) {
  if (!entry.isFile()) continue;
  const file = path.join(entry.parentPath, entry.name);
  check(path.relative(publicDir, file), await readFile(file));
}

const site = process.argv[2];
if (site) {
  const requests = [
    ['/', {}],
    ['/main.dart.js', {}],
    ['/api/health', {}],
    ['/api/generate', { method: 'POST' }],
    ['/api/generate', { method: 'POST', headers: { 'Content-Type': 'application/pdf' }, body: 'x' }],
  ];
  for (const [route, init] of requests) {
    const response = await fetch(new URL(route, site), init);
    const headers = JSON.stringify([...response.headers]);
    const body = Buffer.from(await response.arrayBuffer());
    check(`${init.method ?? 'GET'} ${route}`, Buffer.concat([Buffer.from(headers), body]));
  }
}

if (!keys.length) console.log('Note: no secrets set, so only looking for key-shaped text.');
if (checked === 0) {
  console.log('Nothing to check. Build the web app first.');
  process.exitCode = 1;
} else if (leaks.length) {
  console.log(`LEAK: a secret was found in ${leaks.join(', ')}`);
  process.exitCode = 1;
} else {
  console.log(`Clean: no secrets in ${checked} files and replies.`);
}
