// The Turnstile bot check behind each waitlist form. Adds challenger to window.Respiro: one per form,
// run() resolves with a fresh token (or rejects with 'unloaded' or 'challenge'), reset() readies the next.
(function () {
  'use strict';

  // The real site key works only on islaos.org; local runs use Cloudflare's always-passing test key
  // (README, Waitlist).
  const local = ['localhost', '127.0.0.1'].includes(location.hostname);
  const SITEKEY = '0x4AAAAAAFQkM-j5twyo_aLZ';
  const sitekey = local ? '1x00000000000000000000AA' : SITEKEY;

  function challenger(box) {
    // One widget per form, rendered on its first submission and reset after each one, so every
    // submission runs its own challenge and sends a fresh token.
    let widget = null;
    let pending = null;

    function settle(outcome, value) {
      const waiting = pending;
      pending = null;
      if (waiting) waiting[outcome](value);
    }

    function run() {
      const turnstile = window.turnstile;
      if (!turnstile) return Promise.reject(new Error('unloaded'));
      return new Promise((resolve, reject) => {
        pending = { resolve, reject };
        const fail = () => settle('reject', new Error('challenge'));
        if (widget === null) {
          widget = turnstile.render(box, {
            sitekey,
            action: 'waitlist',
            execution: 'execute',
            appearance: 'execute',
            theme: document.documentElement.dataset.theme === 'dark' ? 'dark' : 'light',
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

    return {
      run,
      reset() {
        if (widget !== null) window.turnstile.reset(widget);
      },
    };
  }

  window.Respiro.challenger = challenger;
})();
