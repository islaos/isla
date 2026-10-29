// Explorer demos: the panel, the glances carousel and notifications, live on the desk's island.
(function () {
  'use strict';

  const { Glances } = window.Isla;
  const S = window.IslaSite;
  const X = window.IslaExplorer;
  const { SAMPLE } = S;

  // Defines `name` (or reuses it when `data` is null) and shows it, shrunk
  // to the desk on a phone; the play's end gives the island its scale back.
  X.grow = (ctx, name, data) => {
    const isl = ctx.island;
    const v = data ? isl.define(name, data) : isl.views[name];
    isl.show(name);
    const k = Math.min(1, (ctx.W - 16) / v.width);
    if (k < 1 && !ctx.k) ctx.onEnd(() => isl.setScale(1));
    if (k < 1 || ctx.k) isl.setScale((ctx.k = k));
    return v;
  };
  const grow = X.grow;

  // The panel with sample history; its dock plays the app's own demo.
  const panelData = (ctx) => ({
    view: 'expanded',
    time: S.now(),
    date: S.today(),
    track: S.TRACKS.happen,
    temp: SAMPLE.weather.temp,
    weatherIcon: SAMPLE.weather.icon,
    history: SAMPLE.messages.map((m, i) => ({ app: m.app, summary: m.from, body: m.text, time: 5 + i * 7 + ' min ago' })),
    onApp: (id) => (X.tierOf(id) ? ctx.play(id) : ctx.say('That app has no demo here yet.')),
  });

  X.view(
    'panel',
    (ctx) => {
      grow(ctx, 'x-panel', panelData(ctx));
      ctx.say((ctx.detail.via === 'click' ? 'A click on the pill opens it. ' : '') + 'Its dock opens the apps: try **Spotify**, **WhatsApp** or **Files**.');
    },
    {
      watch: [
        (ctx) => (grow(ctx, 'x-panel', panelData(ctx)), ctx.say('A click on the pill opens the panel.'), 2600),
        (ctx) => (grow(ctx, 'x-panel-app', { view: 'spotify', track: S.TRACKS.happen }), ctx.say('Its dock opens an app in the island: **Spotify**.'), 2600),
      ],
    }
  );

  // The carousel in the shell's default order; Home's row is the pill at rest.
  const KINDS = ['home', 'calendar', 'timer', 'media', 'lyrics', 'weather'];
  const track = SAMPLE.song.track;

  function glanceData(ctx) {
    const d = Object.assign({}, SAMPLE, {
      time: S.now(),
      track,
      at: track.pos,
      playing: true,
      upNext: 'Paper Lanterns',
      timer: Object.assign({ running: true }, SAMPLE.timer),
      weather: Object.assign({ low: '14\u00b0', high: '22\u00b0', chance: '80%', updated: '12 min ago' }, SAMPLE.weather),
      onJoin: (e) => ctx.say('Joining ' + e.title + ' in Google Meet'),
      onOpenApp: () => ctx.say('Super+Shift+C opens the full calendar.'),
      changed: (kind, said) => {
        const v = ctx.island.views[ctx.island.current];
        if (v && v.update) v.update(d);
        if (said) ctx.say(said);
      },
    });
    return d;
  }

  // Shows glance `i`, its row or (with `card`) its card.
  function glance(ctx, i, card) {
    const d = ctx.gd || (ctx.gd = glanceData(ctx));
    const kind = KINDS[i];
    const back = () => glance(ctx, i);
    ctx.gi = i;
    ctx.gcard = !!card;
    if (!card) {
      if (!i) return ctx.island.show('compact');
      grow(ctx, 'x-g-' + kind, Object.assign({ view: Glances[kind].row }, d));
      return ctx.say(`**${Glances[kind].label}**. Click it to open its card; the wheel or a drag pages on.`);
    }
    if (!i) return grow(ctx, 'x-panel', Object.assign(panelData(ctx), { onClose: back }));
    grow(ctx, 'x-gc-' + kind, Object.assign({ view: Glances[kind].card, onClose: back }, d));
    ctx.say(`The **${Glances[kind].label}** card. Esc closes it.`);
  }

  // The sample clock: the song and the tea timer move on, a second a second.
  function tick(ctx) {
    const d = ctx.gd;
    const t = d.timer;
    d.at = d.at >= track.len ? 0 : d.at + 1;
    if (t.running && t.left > 0) t.left--;
    const v = ctx.island.views[ctx.island.current];
    if (v && v.update) v.update(d);
  }

  const clamp = (i) => Math.max(0, Math.min(KINDS.length - 1, i));

  X.view(
    'glances',
    (ctx) => {
      const body = ctx.island.body;
      let lock = 0;
      let press = null;
      let dragged = false;
      const page = (dir) => glance(ctx, clamp(ctx.gi + dir));
      glance(ctx, clamp(ctx.detail.delta === undefined ? 1 : ctx.detail.delta));
      ctx.every(() => tick(ctx), 1000);
      ctx.on(
        body,
        'wheel',
        (e) => {
          if (ctx.gcard) return;
          e.preventDefault();
          const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
          if (performance.now() < lock || (e.deltaMode === 0 && Math.abs(d) < 4)) return;
          lock = performance.now() + 140;
          page(Math.sign(d));
        },
        { passive: false }
      );
      ctx.on(body, 'pointerdown', (e) => (press = ctx.gcard ? null : e.clientX));
      ctx.on(body, 'pointerup', (e) => {
        const dx = press === null ? 0 : e.clientX - press;
        dragged = Math.abs(dx) > 24;
        if (dragged) page(-Math.sign(dx));
        press = null;
      });
      ctx.on(body, 'click', () => !ctx.gcard && !dragged && glance(ctx, ctx.gi, true));
      return { escape: () => ctx.gcard && (glance(ctx, ctx.gi), true) };
    },
    {
      watch: [
        (ctx) => (glance(ctx, 1), 1300),
        (ctx) => (glance(ctx, 2), 1300),
        (ctx) => (glance(ctx, 3), 1300),
        (ctx) => (glance(ctx, 5), 1300),
        (ctx) => (glance(ctx, 5, true), 2200),
      ],
    }
  );

  // Notifications: a message as a temporary glance for 5 s (held while the
  // pointer is on it), its card with Reply, then Pending.
  const DWELL = 5000;
  const EARLIER = [
    { icon: 'screenshots', from: 'Screenshot captured', text: 'Copied, and saved to Pictures/Screenshots', where: 'Screenshot', when: '5 min ago' },
    { icon: 'calendar', from: 'Design review moved', text: 'Now at 14:00, Google Meet', where: 'Calendar', when: '20 min ago' },
  ];
  const message = (n) => Object.assign({}, SAMPLE.messages[n % SAMPLE.messages.length], { when: 'now' });
  const summary = (m) => (m.where === 'WhatsApp' ? m.from : `${m.from}, ${m.where}`);
  const card = (m, extra) =>
    Object.assign({ view: 'notification', notification: { app: m.app, summary: summary(m), body: m.text, when: m.when, actions: ['Reply'] } }, extra);

  // The message's card (Reply alone) and the Pending card.
  function cards(ctx, N, rest) {
    const open = (m) => {
      N.temp = null;
      N.pending = N.pending.filter((p) => p !== m);
      grow(
        ctx,
        'x-n-card',
        card(m, {
          interactive: true,
          reply: {
            placeholder: 'Reply',
            onSend: () => new Promise((ok) => ctx.later(() => ok(true), ctx.reduced() ? 300 : 900)),
            onSent: () => ctx.live && rest('Sent.'),
          },
        })
      );
      ctx.say(`${m.from}'s message is open. **Reply**, type and press Enter.`);
    };
    const openPending = () => {
      grow(ctx, 'x-n-pc', {
        view: 'card_pending',
        pending: N.pending,
        earlier: N.earlier,
        today: N.pending.length + N.earlier.length,
        onOpen: open,
        onClose: () => rest('Back to rest.'),
        onMarkAll: () => {
          N.earlier = N.pending.concat(N.earlier);
          N.pending = [];
          rest('All read.');
        },
      });
      ctx.say('Pending, then Earlier. Open one, or **Mark all as read**.');
    };
    return { open, openPending };
  }

  function notifications(ctx) {
    const N = { pending: [], earlier: EARLIER.slice(), next: 0, temp: null, left: 0, held: false };
    const rest = (text) => {
      N.temp = null;
      if (N.pending.length) grow(ctx, 'x-n-pg', { view: 'glance_pending', pending: N.pending });
      else ctx.island.show('compact');
      ctx.say(text + (N.pending.length ? ` ${N.pending.length} waiting in Pending: click it.` : ' Use **Another message** for one more.'));
    };
    const { open, openPending } = cards(ctx, N, rest);
    const arrive = () => {
      const m = message(N.next++);
      if (N.temp) N.pending.unshift(N.temp);
      N.temp = m;
      N.left = DWELL;
      grow(ctx, 'x-n-g', { view: 'glance_notification', message: m });
      ctx.say(`${m.from} wrote on ${m.where}. Click the glance to open it; hovering holds it.`);
    };
    // The glance's life ring empties; at 0 the message waits in Pending.
    ctx.every(() => {
      if (!N.temp || ctx.island.current !== 'x-n-g' || N.held) return;
      N.left -= 100;
      ctx.island.views['x-n-g'].tick(N.left / DWELL);
      if (N.left > 0) return;
      N.pending.unshift(N.temp);
      rest(`${N.temp.from}'s message went to Pending.`);
    }, 100);
    const body = ctx.island.body;
    ctx.on(body, 'pointerenter', () => (N.held = true));
    ctx.on(body, 'pointerleave', () => (N.held = false));
    ctx.on(body, 'click', () => {
      const cur = ctx.island.current;
      if (cur === 'x-n-g') open(N.temp);
      else if (cur === 'x-n-pg') openPending();
      else if (cur === 'compact') ctx.play('panel', { via: 'click' });
    });
    X.caption.controls([{ label: 'Another message', run: arrive }]);
    arrive();
    const carded = () => ['x-n-card', 'x-n-pc'].includes(ctx.island.current);
    return { escape: () => carded() && (rest('Closed.'), true) };
  }

  X.view('notifications', notifications, {
    watch: [
      (ctx) => (grow(ctx, 'x-n-g', { view: 'glance_notification', message: message(0) }), ctx.say('A message arrives as a temporary glance.'), 2000),
      (ctx) => (grow(ctx, 'x-n-card', card(message(0))), ctx.say('A click opens it: **Reply** right there. Right click the glance for **Mark as read**.'), 2400),
      (ctx) => (grow(ctx, 'x-n-pg', { view: 'glance_pending', pending: [message(1)] }), ctx.say('One left alone waits in **Pending**.'), 2000),
    ],
  });
})();
