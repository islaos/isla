// The desk's notifications: an arrival as a temporary glance (an ear while the island is busy), its banner with Reply, Pending, the history and Do not disturb.
(function () {
  'use strict';

  const { ear } = window.Isla;
  const X = window.IslaExplorer;
  const F = window.IslaFeatures;
  const isl = X.island;
  const LIFE = 5000;
  const list = [];
  const muted = new Set();
  let seq = 0;

  // The tile picture name of a registered app (assets/img/icons/<name>.svg).
  const tileOf = (app) => {
    const m = app && /img\/icons\/([\w-]+)\.svg$/.exec(app.icon || '');
    return m ? m[1] : null;
  };
  const ago = (e) => {
    const min = Math.round((Date.now() - e.at) / 60000);
    return min < 1 ? 'now' : min + ' min ago';
  };

  // An entry: what the shell keeps of a notification. `msg` is what the
  // glance row reads, `n` the banner's d.notification.
  function entry(o) {
    const n = Object.assign({ when: 'now' }, o.n);
    const actions = (n.actions || []).slice();
    if (o.sample && o.sample.reply && !actions.includes('Reply')) actions.unshift('Reply');
    n.actions = actions;
    const name = o.app ? o.app.name : n.app || 'Isla';
    const msg = { app: tileOf(o.app) || n.app, from: n.summary, where: name, text: n.body, icon: n.icon || o.glyph || 'bell', when: 'now' };
    return Object.assign({ id: ++seq, at: Date.now(), read: false, pending: false, msg, n }, o, { n });
  }

  const pending = () => list.filter((e) => e.pending && !e.read);
  const byMsg = (m) => list.find((e) => e.msg === m);

  // Pending as a glance on the deck while anything waits (PendingRow.qml).
  function syncPending() {
    const deck = X.pill.deck;
    const d = X.pill.data;
    const wait = pending();
    d.pending = wait.map((e) => e.msg);
    d.earlier = list.filter((e) => e.read).slice(0, 4).map((e) => Object.assign({}, e.msg, { when: ago(e) }));
    d.today = list.length;
    const has = deck.order.includes('pending');
    if (wait.length && !has) deck.order.splice(1, 0, 'pending');
    if (!wait.length && has) deck.order = deck.order.filter((k) => k !== 'pending');
    if (wait.length !== +has) deck.compose();
    deck.refresh('pending');
    X.pill.refreshPanel();
  }

  function markRead(e) {
    if (!e || e.read) return;
    e.read = true;
    syncPending();
  }

  // The banner's body (or the history row) opens the app at the message.
  function openApp(e) {
    markRead(e);
    if (e.onOpen) return e.onOpen();
    if (e.app) X.apps.open(e.app.id, e.sample && e.sample.target);
    else X.rest();
  }

  // A chip other than Reply: the app's own hook, else the app opens.
  function act(e, label) {
    const app = e.app;
    const done = (e.onAction && e.onAction(label)) || (app && app.act && app.act(e.sample, label) === true);
    if (!done) return openApp(e);
    markRead(e);
    if (app) X.apps.refresh(app.id);
    X.say(`**${label}**: done${app ? ' in ' + app.name : ''}, without opening it.`);
    X.rest();
  }

  function reply(ctx, e) {
    return {
      placeholder: 'Reply',
      onSend: (text) =>
        new Promise((ok) =>
          ctx.later(() => {
            e.app.reply(e.sample, text);
            X.apps.refresh(e.app.id);
            ok(true);
          }, ctx.reduced() ? 200 : 700)
        ),
      onSent: () => {
        markRead(e);
        X.say(`Sent. The reply is in ${e.app.name}, under the message.`);
        ctx.later(() => X.rest(), 900);
      },
    };
  }

  // The banner (NotificationView.qml): chips, Reply, a click opens the app.
  function card(ctx, e) {
    ctx.mode = 'card';
    const d = { view: 'notification', notification: e.n, interactive: true, onAction: (label) => act(e, label) };
    if (e.app && e.sample && e.sample.reply) d.reply = reply(ctx, e);
    X.grow(ctx, 'x-n-card', d);
    X.say(`The banner. ${d.reply ? '**Reply** answers here; ' : ''}a click on it opens ${e.app ? e.app.name : 'it'} at the message.`);
  }

  function toPending(e) {
    e.pending = true;
    syncPending();
  }

  // The temporary glance: 5 s of life (held under the pointer), a click
  // opens the banner, a right click its quick actions.
  function notice(ctx) {
    const e = ctx.detail.entry;
    if (ctx.detail.card) return card(ctx, e) || noticeKeys(ctx, e);
    ctx.mode = 'temp';
    let left = LIFE;
    let held = false;
    const v = X.grow(ctx, 'x-n-g', { view: 'glance_notification', message: e.msg });
    X.say(`${e.msg.from}, ${e.msg.where}. Click the glance for its banner; right click for its quick actions.`);
    ctx.on(isl.body, 'pointerenter', () => (held = true));
    ctx.on(isl.body, 'pointerleave', () => (held = false));
    ctx.every(() => {
      if (ctx.mode !== 'temp' || held) return;
      left -= 100;
      v.tick(left / LIFE);
      if (left > 0) return;
      toPending(e);
      X.rest();
      X.pill.show('pending');
      X.say('It waits in **Pending**: click the glance for the list.');
    }, 100);
    ctx.on(isl.body, 'contextmenu', (ev) => {
      if (ctx.mode !== 'temp') return;
      ev.preventDefault();
      quick(e);
    });
    return noticeKeys(ctx, e);
  }
  function noticeKeys(ctx, e) {
    ctx.on(isl.body, 'click', (ev) => {
      if (ctx.mode === 'temp') return card(ctx, e);
      if (ctx.mode === 'card' && !ev.target.closest('button, textarea, input, .i-n-foot')) openApp(e);
    });
    return { escape: () => (toPending(e), false) };
  }

  // Glances.notification's quick actions, run on this entry.
  function quick(e) {
    const d = X.pill.data;
    Object.assign(d, {
      message: e.msg,
      onReply: () => X.open('notice', { entry: e, card: true, keep: true }),
      onRead: () => (markRead(e), X.rest()),
      onMute: () => {
        if (e.app) muted.add(e.app.id);
        markRead(e);
        X.rest();
        X.say(`${e.msg.where} is muted for 1 h: its messages go straight to the history.`);
      },
    });
    X.pill.deck.menu.show('notification', null, false);
  }

  X.view('notice', notice, F.byId('notifications'));

  // A new notification: quiet under Do not disturb or a mute, an ear while
  // a surface holds the island, else the temporary glance.
  function post(o) {
    const e = entry(o);
    list.unshift(e);
    const quiet = (X.state.dnd && !e.n.critical) || (e.app && muted.has(e.app.id));
    if (quiet) {
      toPending(e);
      return X.say(`${e.msg.from}: ${X.state.dnd ? 'Do not disturb is on, so no banner;' : 'muted, so no banner;'} it waits in Pending and the panel.`);
    }
    if (X.current && X.current.id !== 'notice') {
      toPending(e);
      const app = e.msg.app && ['whatsapp', 'slack'].includes(e.msg.app) ? e.msg.app : null;
      ear(isl, { app, icon: e.msg.icon, who: e.msg.from, onOpen: () => X.open('notice', { entry: e, card: true }) });
      return X.say(`${e.msg.from} wrote while the island was busy: the ear buds out. Click it for the banner.`);
    }
    if (X.current) toPending(X.current.ctx.detail.entry);
    X.open('notice', { entry: e });
    syncPending();
  }

  X.notify = {
    post,
    // A sample from an app: into the app's own data, then the arrival.
    deliver(app, sample) {
      app.deliver(sample);
      X.apps.refresh(app.id);
      post({ app, sample, n: sample.notification });
    },
    unread: (id) => list.filter((e) => !e.read && e.app && e.app.id === id).length,
    // The panel's history rows, newest first.
    recent: () =>
      list.slice(0, 3).map((e) => {
        const tile = tileOf(e.app);
        return { app: tile, glyph: tile ? null : e.msg.icon, summary: e.n.summary, body: e.n.body, time: ago(e), entry: e };
      }),
    openEntry: (row) => openApp(row.entry),
    panelAction(kind) {
      if (kind === 'dnd') return X.set('dnd', !X.state.dnd);
      if (kind === 'clear') return X.notify.clear();
      X.notify.screen();
    },
    // The notifications screen: the Pending card, from the panel or Pending.
    screen() {
      if (!X.pill.show('pending', true)) X.say('Nothing waits in Pending. Simulate a notification to fill it.');
    },
    // Super+Shift+N: clear what shows and what waits.
    clear() {
      list.forEach((e) => (e.read = true));
      if (X.isOpen('notice')) X.rest();
      syncPending();
      X.say('Cleared: nothing waits in Pending.');
    },
  };

  // The Pending card's own buttons, on the deck's sample object.
  Object.assign(X.pill.data, {
    onOpen: (m) => {
      const e = byMsg(m);
      if (e) X.open('notice', { entry: e, card: true });
    },
    onMarkAll: () => X.notify.clear(),
    onOpenPending: () => X.notify.screen(),
  });
  X.on('state', ({ key, value }) => key === 'dnd' && X.say(value ? 'Do not disturb is on: banners wait in the history, critical ones aside.' : 'Do not disturb is off.'));
})();
