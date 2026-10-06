// The passing banners: the track peek and the notification Live Activity.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art, waveform } = window.Isla;
  const { DEFAULT_TRACK } = window.IslaParts;

  // TrackPeekView.qml: 360 by 56, 38 px art at x 10, title, artist and a waveform.
  Views.peek = (d) => {
    const t = d.track || DEFAULT_TRACK;
    const row = rv(
      h('div', 'i-peek', [
        art(t.tone, 38, 9),
        h('div', 'i-peek-text', [h('b', null, t.title), h('span', null, t.artist)]),
        waveform(),
      ]),
      80,
      '0.94'
    );
    return { el: h('div', 'i-view-inner', row), w: 360, h: 56, radius: 26 };
  };

  // The head's trailing meta: how many more are waiting, and when.
  function notificationMeta(n) {
    const meta = h('span', 'i-n-meta');
    if (n.waiting) meta.append(h('span', 'i-n-badge', '+' + n.waiting));
    meta.append(h('span', 'i-n-now', n.when || 'now'));
    return meta;
  }

  // Action chips; with `interactive` they are buttons calling `onAction`.
  function notificationActions(d, n) {
    return (n.actions || []).map((label, i) => {
      const b = h(d.interactive ? 'button' : 'span', 'i-n-action', label);
      if (d.interactive) {
        b.type = 'button';
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          if (d.onAction) d.onAction(label, i);
        });
      }
      return b;
    });
  }

  // The app glyph, or the sender's picture when there is one.
  function notificationPicture(n) {
    const pic = rv(h('span', 'i-n-pic' + (n.picture ? ' is-picture' : ''), n.picture || glyph(n.icon || 'bell')), 60, '0.9');
    pic.style.setProperty('--tone', n.tone || 'var(--accent)');
    return pic;
  }

  // NotificationView.qml: a Live Activity banner, 440 wide, radius 30.
  Views.notification = (d) => {
    const n = d.notification || {};
    const meta = notificationMeta(n);
    const actions = notificationActions(d, n);
    const body = h('div', 'i-notification', [
      notificationPicture(n),
      h('div', 'i-n-text', [
        rv(h('div', 'i-n-head', [h('b', null, n.summary || ''), meta]), 90),
        rv(h('p', 'i-n-body', n.body || ''), 120),
        actions.length ? rv(h('div', 'i-n-actions', actions), 160) : null,
      ]),
    ]);
    return { el: h('div', 'i-view-inner', body), w: 440, radius: 30 };
  };
})();
