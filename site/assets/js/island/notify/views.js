// The Notification and Pending glances: the temporary row with its life ring, the Pending row, and their registry entries.
(function () {
  'use strict';

  const { Views, Glances, h, glyph, rv, appIcon } = window.Isla;
  const SVGNS = 'http://www.w3.org/2000/svg';
  const APPS = { whatsapp: 'WhatsApp', slack: 'Slack' };
  // The ring's arc takes the app's brand colour (NotificationRow.qml toneFor).
  const RING = { whatsapp: '#25d366', slack: '#ecb22e' };

  // A message as the notification views read it: d.message, else the
  // first of d.messages ({ app, from, where, text, tone, when }).
  const messageOf = (d) => d.message || (d.messages || [])[0] || {};
  const appName = (m) => APPS[m.app] || m.where || 'the app';
  const call = (fn, arg) => () => fn && fn(arg);

  // The app's tile, or a glyph chip when the app has none.
  function picture(m, size) {
    if (APPS[m.app]) return appIcon(m.app, size);
    const chip = h('span', 'i-ng-chip', glyph(m.icon || 'bell'));
    chip.style.setProperty('--size', size + 'px');
    return chip;
  }

  // LifeRing.qml: 18 px, stroke 2.5, a faint track under an arc that
  // empties clockwise from the top. `set(1)` is full, `set(0)` empty.
  function lifeRing(app) {
    const svg = document.createElementNS(SVGNS, 'svg');
    svg.setAttribute('class', 'i-life');
    svg.setAttribute('viewBox', '0 0 18 18');
    svg.setAttribute('aria-hidden', 'true');
    svg.innerHTML =
      '<circle class="i-life-track" cx="9" cy="9" r="7.75"/>' +
      '<circle class="i-life-arc" cx="9" cy="9" r="7.75" pathLength="1" transform="rotate(-90 9 9)"/>';
    const arc = svg.lastChild;
    arc.style.stroke = RING[app] || 'var(--accent)';
    return {
      el: svg,
      set(v) {
        const left = Math.max(0, Math.min(1, v));
        arc.style.strokeDashoffset = (1 - left).toFixed(4);
        arc.style.opacity = left > 0.005 ? '1' : '0';
      },
    };
  }

  // NotificationRow.qml: 56 / 26, padding 0 16 0 10, gap 12: the app tile
  // 36, the sender 14 bold with the place 11 faint beside it, the text 12
  // dim on one line (at most 300), "now" 12 faint, then the ring of its
  // 5 s. `d.left` (1 to 0) is the time left; `tick(left)` moves the ring.
  Views.glance_notification = (d) => {
    const m = messageOf(d);
    const ring = lifeRing(m.app);
    ring.set(d.left === undefined ? 1 : d.left);
    const text = h('span', 'i-ng-text', [
      h('span', 'i-ng-head', [h('b', null, m.from || ''), h('span', 'i-ng-app', m.where || appName(m))]),
      h('span', 'i-ng-body', m.text || ''),
    ]);
    const row = rv(h('div', 'i-ng', [picture(m, 36), text, h('span', 'i-ng-now', m.when || 'now'), ring.el]), 80, '0.94');
    return { el: h('div', 'i-view-inner', row), w: 'fit', h: 56, radius: 26, pad: 0, tick: (left) => ring.set(left) };
  };

  // PendingRow.qml: 32 / 16, padding 0 14, gap 8: the accent bell 15, the
  // count on an 18 px accent badge, "pending" 14 bold 3 px closer.
  // `d.pending` (default d.messages) is what waits.
  Views.glance_pending = (d) => {
    const count = (d.pending || d.messages || []).length;
    const row = rv(
      h('div', 'i-pg', [glyph('bell', 'i-pg-bell'), h('span', 'i-pg-badge', String(count)), h('b', 'i-pg-word', 'pending')]),
      80,
      '0.94'
    );
    return { el: h('div', 'i-view-inner', row), w: 'fit', h: 32, radius: 16, pad: 0 };
  };

  // Quick actions (gestures SPEC 4.4). Neither can bubble.
  Glances.notification = {
    label: 'Notification',
    icon: 'bell',
    row: 'glance_notification',
    card: 'notification',
    mini: () => null,
    actions: (d) => {
      const m = messageOf(d);
      return [
        APPS[m.app] ? { icon: 'reply', label: 'Reply', hint: 'R', run: call(d.onReply, m) } : null,
        { icon: 'check', label: 'Mark as read', hint: '', run: call(d.onRead, m) },
        { icon: 'bell_off', label: 'Mute ' + appName(m) + ' for 1 h', hint: '', run: call(d.onMute, m) },
      ].filter(Boolean);
    },
  };
  Glances.pending = {
    label: 'Pending',
    icon: 'bell',
    row: 'glance_pending',
    card: 'card_pending',
    mini: () => null,
    actions: (d) => [
      { icon: 'check_all', label: 'Mark all as read', hint: '', run: call(d.onMarkAll) },
      { icon: 'tray_full', label: 'Open pending', hint: '', run: call(d.onOpenPending) },
    ],
  };

  Object.assign(window.IslaParts, { notifyPicture: picture, notifyAppName: appName });
})();
