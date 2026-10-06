// The passing banners: the track peek and the notification card, with its reply field.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art, waveform, appIcon } = window.Isla;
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

  // Action chips; with `interactive` they are buttons calling `onAction`,
  // and with a `reply` the Reply chip opens the reply field instead.
  function notificationActions(d, n, reply) {
    return (n.actions || []).map((label, i) => {
      const replies = reply && label === 'Reply';
      const b = h(d.interactive ? 'button' : 'span', 'i-n-action', [replies ? glyph('reply') : null, label]);
      if (d.interactive) {
        b.type = 'button';
        b.addEventListener('click', (e) => {
          e.stopPropagation();
          if (replies) reply();
          else if (d.onAction) d.onAction(label, i);
        });
      }
      return b;
    });
  }

  // The sender's picture, the app's tile, or the app glyph.
  function notificationPicture(n) {
    const kind = n.picture ? ' is-picture' : n.app ? ' is-app' : '';
    const inner = n.picture || (n.app ? appIcon(n.app, 48) : glyph(n.icon || 'bell'));
    const pic = rv(h('span', 'i-n-pic' + kind, inner), 60, '0.9');
    pic.style.setProperty('--tone', n.tone || 'var(--accent)');
    return pic;
  }

  // With `d.reply` (NotificationView.qml), Reply swaps the chips in `foot`
  // for a ReplyField; Esc in the field brings the chips back. Returns the
  // function that opens it, or null.
  function replySwap(d, foot, chips, view) {
    if (!d.reply) return null;
    const resize = () => view.onResize && view.onResize();
    const field = window.IslaParts.replyField(
      Object.assign({}, d.reply, {
        onResize: resize,
        onCancel: () => {
          foot.replaceChildren(chips);
          resize();
          const first = chips.querySelector('button');
          if (first) first.focus({ preventScroll: true });
        },
      })
    );
    return () => {
      foot.replaceChildren(field.el);
      resize();
      field.focus();
    };
  }

  // NotificationView.qml: the open notification, 440 wide, radius 30.
  // `d.notification`: { summary, body, actions, icon, tone, picture, app,
  // waiting, when }; `d.interactive`, `d.onAction(label, i)`; `d.reply`:
  // { placeholder, onSend(text) -> Promise<boolean>, onSent() } for the
  // Reply chip. `view.reply()` opens the field straight away.
  Views.notification = (d) => {
    const n = d.notification || {};
    const view = { w: 440, radius: 30, onResize: null, reply: null };
    const foot = h('div', 'i-n-foot');
    const chips = h('div', 'i-n-actions');
    view.reply = replySwap(d, foot, chips, view);
    const actions = notificationActions(d, n, view.reply);
    chips.append(...actions);
    foot.append(chips);
    const body = h('div', 'i-notification', [
      notificationPicture(n),
      h('div', 'i-n-text', [
        rv(h('div', 'i-n-head', [h('b', null, n.summary || ''), notificationMeta(n)]), 90),
        rv(h('p', 'i-n-body', n.body || ''), 120),
        actions.length ? rv(foot, 160) : null,
      ]),
    ]);
    view.el = h('div', 'i-view-inner', body);
    return view;
  };
})();
