import { createHash, timingSafeEqual } from 'node:crypto';
import { UserError } from './errors.js';
import { createLimit, visitor } from './http.js';

// Slows down guessing. The real protection is a long random code.
const wrongGuesses = createLimit(5);

/**
 * Only people with the code may use the AI allowance. On your own computer the
 * code is optional. Online a missing setting blocks everyone, not no one.
 */
export function checkAccess(request) {
  const code = tidy(process.env.ACCESS_CODE);
  if (!code) {
    if (!process.env.VERCEL) return;
    throw new UserError(503, "AI decks are switched off: the server has no access code set.");
  }

  const from = visitor(request);
  if (wrongGuesses.reached(from)) {
    throw new UserError(429, 'Too many wrong codes. Wait 10 minutes and try again.');
  }
  const given = tidy(request.headers.get('x-access-code'));
  if (!given) {
    throw new UserError(401, 'Making decks with AI needs an access code. Ask the owner for one.');
  }
  if (!same(given, code)) {
    wrongGuesses.add(from);
    throw new UserError(401, "That access code isn't right. Check it and try again.");
  }
}

/** Capitals, spaces and dashes don't matter, which makes a code easier to type. */
const tidy = (code) => (code ?? '').replace(/[\s-]/g, '').toUpperCase();

/** Hashing gives both sides one length, which timingSafeEqual needs. */
const same = (a, b) => timingSafeEqual(hash(a), hash(b));
const hash = (text) => createHash('sha256').update(text).digest();
