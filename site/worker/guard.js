// The waitlist's bot guards: a per-IP rate limit and the Turnstile check of each submission's token.

const SITEVERIFY = 'https://challenges.cloudflare.com/turnstile/v0/siteverify';
const ACTION = 'waitlist';

// The /64 prefix of an IPv6 address, written in full, "::" expanded.
function prefix64(ip) {
  const [head, tail] = ip.split('::');
  const front = head ? head.split(':') : [];
  const back = tail ? tail.split(':') : [];
  const zeros = tail === undefined ? [] : Array(8 - front.length - back.length).fill('0');
  return [...front, ...zeros, ...back].slice(0, 4).join(':') + '::/64';
}

// The rate limit key: the IPv4 address, or the /64 of an IPv6 one, since one
// connection can rotate addresses freely inside its /64.
function clientKey(request) {
  const ip = request.headers.get('cf-connecting-ip') || 'unknown';
  return ip.includes(':') ? prefix64(ip) : ip;
}

// True while this client stays under the WAITLIST_LIMIT binding's limit. The
// binding counts per Cloudflare location, so a client routed through several
// locations gets that many allowances; Turnstile is the check that holds.
export async function underLimit(request, env) {
  const { success } = await env.WAITLIST_LIMIT.limit({ key: clientKey(request) });
  return success;
}

// True when Cloudflare accepts the Turnstile token for this visitor. A token
// counts once, so each submission needs a fresh challenge. The test secret
// local runs use answers without an action, so only a real action must match.
export async function passedChallenge(token, request, env) {
  if (typeof token !== 'string' || !token || token.length > 2048) return false;
  const form = new FormData();
  form.append('secret', env.TURNSTILE_SECRET);
  form.append('response', token);
  const ip = request.headers.get('cf-connecting-ip');
  if (ip) form.append('remoteip', ip);
  const res = await fetch(SITEVERIFY, { method: 'POST', body: form });
  if (!res.ok) return false;
  const outcome = await res.json();
  return outcome.success === true && (!outcome.action || outcome.action === ACTION);
}
