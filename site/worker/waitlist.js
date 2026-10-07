// The site's Worker: POST /api/waitlist stores an email in KV; every other path is a static asset.

import { passedChallenge, underLimit } from './guard.js';

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MAX_BODY = 1024;
const MAX_EMAIL = 254;

function reply(status, body, headers = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json', 'cache-control': 'no-store', ...headers },
  });
}

// The body as an object, or null when it is too large or not a JSON object.
async function readBody(request) {
  const text = await request.text();
  if (text.length > MAX_BODY) return null;
  try {
    const body = JSON.parse(text);
    return body && typeof body === 'object' ? body : null;
  } catch {
    return null;
  }
}

// Cheap checks first: the rate limit counts every attempt, the Turnstile call comes last.
async function join(request, env) {
  if (request.method !== 'POST') return reply(405, { error: 'method' }, { allow: 'POST' });
  const origin = request.headers.get('origin');
  if (origin && origin !== new URL(request.url).origin) return reply(403, { error: 'origin' });
  if (!(await underLimit(request, env))) return reply(429, { error: 'rate' }, { 'retry-after': '60' });
  const body = await readBody(request);
  if (!body) return reply(400, { error: 'body' });
  // The honeypot: a field people never see, so only bots fill it. They get a quiet success.
  if (body.website) return reply(200, { ok: true });
  const email = typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
  if (email.length > MAX_EMAIL || !EMAIL.test(email)) return reply(400, { error: 'email' });
  if (!(await passedChallenge(body.token, request, env))) return reply(403, { error: 'challenge' });
  const key = 'email:' + email;
  // Joining twice answers the same, and keeps the first date.
  if ((await env.WAITLIST.get(key)) === null) {
    await env.WAITLIST.put(key, JSON.stringify({ joinedAt: new Date().toISOString() }));
  }
  return reply(200, { ok: true });
}

export default {
  fetch(request, env) {
    const { pathname } = new URL(request.url);
    return pathname === '/api/waitlist' ? join(request, env) : env.ASSETS.fetch(request);
  },
};
