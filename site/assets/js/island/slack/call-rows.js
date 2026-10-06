// The call glance's rows on the pill (ringing, live, sharing, ended) and its bubble mini.
(function () {
  'use strict';

  const { Views, G, h, glyph, rv, waveform, appIcon } = window.Isla;
  const { clock, callOf, liveDot, glyphButton } = window.IslaParts.call;

  // RingRow.qml: 64 tall, radius 32, 420 wide: the Slack tile 36, the
  // caller over where, Decline (danger) and Answer (success, breathing).
  function ringing(c) {
    const answer = glyphButton('i-ring-btn is-answer', 'phone', 'Answer', () => c.emit('answer'));
    const row = h('div', 'i-call-ring', [
      appIcon('slack', 36),
      h('div', 'i-call-who', [h('b', null, c.caller), h('span', null, 'Huddle in ' + c.where)]),
      h('div', 'i-call-answers', [glyphButton('i-ring-btn is-decline', 'phone_hangup', 'Decline', () => c.emit('decline')), answer]),
    ]);
    return { row: rv(row, 70, '0.94'), w: 420, h: 64, radius: 32 };
  }

  // The mic, relit in place by `setMic` so a pressed mic keeps the focus.
  function setMic(b, muted) {
    const label = muted ? 'Unmute microphone' : 'Mute microphone';
    b.className = 'i-call-mic' + (muted ? ' is-muted' : '');
    b.firstChild.textContent = G[muted ? 'microphone_off' : 'microphone'];
    b.setAttribute('aria-label', label);
    b.setAttribute('aria-pressed', muted ? 'true' : 'false');
    b.title = label;
  }
  function micButton(c) {
    const b = glyphButton('i-call-mic', 'microphone', 'Mute microphone', () => c.emit('mute'));
    setMic(b, c.muted);
    return b;
  }

  // The row's title opens the card (a click anywhere on the row does too).
  function openButton(c, text) {
    const b = h('button', 'i-call-title', text);
    b.type = 'button';
    b.setAttribute('aria-label', text + ', open the call card');
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      c.emit('card');
    });
    return b;
  }

  // CallRow.qml live: 32 tall, padding 0 14, gap 8: the green dot, the
  // title bold, the elapsed time in green, the speaking wave and the mic.
  function live(c, parts) {
    parts.time = h('span', 'i-call-time', clock(c.elapsed));
    parts.mic = micButton(c);
    const wave = waveform();
    wave.classList.add('i-call-wave');
    const row = h('div', 'i-call-live', [liveDot(), openButton(c, 'Huddle ' + c.where), parts.time, wave, parts.mic]);
    return { row: rv(row, 90, '0.9'), w: 'fit', h: 32, radius: 16 };
  }

  // The sharing form of the huddle on the pill (the mocks' sharing
  // segment): a pulsing red dot, Sharing, the huddle's time and Stop.
  function sharing(c, parts) {
    parts.time = h('span', 'i-call-time is-dim', clock(c.elapsed));
    const stop = h('button', 'i-call-stop', [glyph('stop'), 'Stop']);
    stop.type = 'button';
    stop.addEventListener('click', (e) => {
      e.stopPropagation();
      c.emit('stop');
    });
    const row = h('div', 'i-call-live is-sharing', [liveDot('danger'), openButton(c, 'Sharing'), parts.time, stop]);
    return { row: rv(row, 90, '0.9'), w: 'fit', h: 32, radius: 16 };
  }

  // EndedNote.qml: "Call ended, 8 min", 40 tall, radius 20.
  function ended(c) {
    const text = h('span', null, [h('b', null, 'Call ended'), h('span', 'i-dim', ', ' + c.endedMin + ' min')]);
    const row = h('div', 'i-call-ended', [glyph('phone_hangup', 'i-dim'), text]);
    return { row: rv(row, 80, '0.92'), w: 'fit', h: 40, radius: 20 };
  }

  const FORMS = { ringing, live, sharing, ended };

  // `d` is the page's sample object: `d.huddle`, `d.state`, and optional
  // `d.elapsed` (seconds), `d.muted`, `d.endedMin`, `d.onAction(id)`
  // (answer, decline, mute, stop, card). `update(d)` moves the clock and mic.
  Views.glance_call = (d) => {
    const c = callOf(d);
    const parts = {};
    const form = (FORMS[c.state] || live)(c, parts);
    const el = h('div', 'i-view-inner i-call', form.row);
    return {
      el,
      w: form.w,
      h: form.h,
      radius: form.radius,
      update(next) {
        const n = callOf(next);
        if (parts.time) parts.time.textContent = clock(n.elapsed);
        if (parts.mic) setMic(parts.mic, n.muted);
      },
    };
  };

  // CallMini.qml: the bubble's 32 px content, the dot, the elapsed time in
  // green and the mic; the dot and "8 min" once it ended.
  function callMini(d) {
    const c = callOf(d);
    if (c.state === 'ringing') return null;
    if (c.state === 'ended') return h('span', 'i-call-mini', [liveDot('off'), h('b', null, c.endedMin + ' min')]);
    return h('span', 'i-call-mini', [
      liveDot(c.sharing ? 'danger' : ''),
      h('b', 'i-call-time', clock(c.elapsed)),
      glyph(c.muted ? 'microphone_off' : 'microphone', c.muted ? 'is-muted' : ''),
    ]);
  }

  window.IslaParts.call.callMini = callMini;
})();
