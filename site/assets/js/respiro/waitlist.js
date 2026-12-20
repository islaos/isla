// The waitlist forms, in the hero and the outro: each runs a Turnstile challenge, posts the email and
// its token to the site's Worker (worker/, POST /api/waitlist), and says how it went. On success the
// fixed pill shows that you joined. Runs after page.js (window.Respiro.fixed) and turnstile.js.
(function () {
  'use strict';

  const { $, $$, still } = window.Respiro;

  const MESSAGES = {
    busy: 'Checking you are not a bot...',
    ok: "You're on the list. News arrives when the first islaOS image is out.",
    empty: 'Enter your email address to join the waitlist.',
    email: "That email doesn't look right. Check it and try again.",
    rate: 'Too many tries. Wait a minute and try again.',
    challenge: "The bot check didn't pass. Try again.",
    unloaded: "The bot check couldn't load. Reload the page and try again.",
    failed: 'Something went wrong. Try again in a moment.',
  };

  // The waitlist funnel in Google Analytics (budget/analytics.js): never the email or anything else personal.
  const track = (name, params) => window.IslaAnalytics?.track(name, params);

  // Links to #waitlist land on the outro's form, ready to type in.
  const outroEmail = $('#outro-email');
  $$('a[href="#waitlist"]').forEach((link) =>
    link.addEventListener('click', (event) => {
      event.preventDefault();
      outroEmail.closest('form').scrollIntoView({ behavior: still() ? 'auto' : 'smooth', block: 'center' });
      outroEmail.focus({ preventScroll: true });
    })
  );

  // Shows that you joined in the fixed pill for a few seconds, then hands it back to the page.
  function celebrate(email) {
    const pill = window.Respiro.fixed;
    if (!pill) return;
    $$('.jn-mail', pill.host).forEach((e) => (e.textContent = email));
    pill.clear();
    pill.busy = true;
    pill.set('joined');
    pill.later(3600, () => {
      pill.busy = false;
      pill.set(pill.want || 'restmusic');
    });
  }

  function wire(form) {
    const input = $('input[type="email"]', form);
    const submit = $('button[type="submit"]', form);
    const status = form.parentElement.querySelector('.form-msg');
    const challenge = window.Respiro.challenger(form.parentElement.querySelector('.ts'));

    function say(key, tone) {
      status.textContent = MESSAGES[key];
      status.dataset.tone = tone;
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
        token = await challenge.run();
      } catch (error) {
        return error.message === 'unloaded' ? 'unloaded' : 'challenge';
      }
      const fields = { email: String(data.get('email')), website: String(data.get('website') || ''), token };
      return send(fields).catch(() => 'failed');
    }

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const email = input.value.trim();
      if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        say(email ? 'email' : 'empty', 'error');
        input.setAttribute('aria-invalid', 'true');
        input.focus();
        return;
      }
      input.removeAttribute('aria-invalid');
      submit.disabled = true;
      track('waitlist_submit');
      say('busy', 'busy');
      const result = await join(new FormData(form));
      challenge.reset();
      submit.disabled = false;
      if (result === 'ok') {
        form.reset();
        track('waitlist_signup');
        celebrate(email);
      } else {
        track('waitlist_error', { reason: result });
        if (result === 'email') input.setAttribute('aria-invalid', 'true');
      }
      say(result, result === 'ok' ? 'ok' : 'error');
    });

    input.addEventListener('input', () => {
      if (!input.hasAttribute('aria-invalid')) return;
      input.removeAttribute('aria-invalid');
      status.textContent = '';
      delete status.dataset.tone;
    });
  }

  $$('form[data-waitlist]').forEach(wire);
})();
