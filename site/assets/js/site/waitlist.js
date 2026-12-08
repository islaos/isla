// The waitlist form: runs a Turnstile challenge, posts the email and its token to the site's Worker, says how it went.
(function () {
  'use strict';

  const { reduced } = window.Isla;
  const { $, $$ } = window.IslaSite;

  const form = $('#waitlist');
  const email = $('#waitlist-email');
  const status = $('#waitlist-status');
  const submit = $('button[type="submit"]', form);

  // The real site key works only on islaos.org; local runs use
  // Cloudflare's always-passing test key (README, Waitlist).
  const local = ['localhost', '127.0.0.1'].includes(location.hostname);
  const sitekey = local ? '1x00000000000000000000AA' : form.dataset.sitekey;

  const MESSAGES = {
    ok: "You're on the list. I'll write when the first islaOS image is out, and with news after it.",
    email: "That email doesn't look right. Check it and try again.",
    rate: 'Too many tries. Wait a minute and try again.',
    challenge: "The bot check didn't pass. Try again.",
    unloaded: "The bot check couldn't load. Reload the page and try again.",
    failed: 'Something went wrong. Try again in a moment.',
  };

  // The waitlist funnel in Google Analytics (budget/analytics.js): never the email or anything else personal.
  const track = (name, params) => window.IslaAnalytics?.track(name, params);

  // The header and outro buttons bring the hero's form into view, ready to type in.
  $$('a[href="#waitlist"]').forEach((link) =>
    link.addEventListener('click', (event) => {
      event.preventDefault();
      form.scrollIntoView({ behavior: reduced() ? 'auto' : 'smooth', block: 'center' });
      email.focus({ preventScroll: true });
    })
  );

  function say(key, tone) {
    status.textContent = key in MESSAGES ? MESSAGES[key] : key;
    status.dataset.tone = tone;
  }

  // One widget, rendered on the first submission and reset after each one, so
  // every submission runs its own challenge and sends a fresh token.
  let widget = null;
  let pending = null;

  function settle(outcome, value) {
    const waiting = pending;
    pending = null;
    if (waiting) waiting[outcome](value);
  }

  function challenge() {
    const turnstile = window.turnstile;
    if (!turnstile) return Promise.reject(new Error('unloaded'));
    return new Promise((resolve, reject) => {
      pending = { resolve, reject };
      const fail = () => settle('reject', new Error('challenge'));
      if (widget === null) {
        widget = turnstile.render('#waitlist-check', {
          sitekey,
          action: 'waitlist',
          execution: 'execute',
          appearance: 'execute',
          theme: 'dark',
          retry: 'never',
          callback: (token) => settle('resolve', token),
          'error-callback': fail,
          'expired-callback': fail,
          'timeout-callback': fail,
        });
      }
      turnstile.execute(widget);
    });
  }

  async function send(fields) {
    const res = await fetch('/api/waitlist', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(fields),
    });
    if (res.ok) return 'ok';
    const body = await res.json().catch(() => ({}));
    return ['email', 'rate', 'challenge'].includes(body.error) ? body.error : 'failed';
  }

  async function join(data) {
    let token;
    try {
      token = await challenge();
    } catch (error) {
      return error.message === 'unloaded' ? 'unloaded' : 'challenge';
    }
    const fields = { email: String(data.get('email')), website: String(data.get('website') || ''), token };
    return send(fields).catch(() => 'failed');
  }

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    submit.disabled = true;
    track('waitlist_submit');
    say('Checking you are not a bot...', 'busy');
    const result = await join(new FormData(form));
    if (widget !== null) window.turnstile.reset(widget);
    submit.disabled = false;
    if (result === 'ok') {
      form.reset();
      track('waitlist_signup');
    } else {
      track('waitlist_error', { reason: result });
    }
    say(result, result === 'ok' ? 'ok' : 'error');
  });
})();
