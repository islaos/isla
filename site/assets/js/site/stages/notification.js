// The notifications stage: a message as a temporary glance, a reply from its card, an ear while an app is open, and Pending.
(function () {
  'use strict';

  const { Ticker, reduced, ear } = window.Isla;
  const { $, now, wait, SAMPLE, TRACKS, stageIsland, stages, onceVisible } = window.IslaSite;
  const DWELL = 5000; // ms a temporary notification stays (NotificationCenter.qml)
  const IDLE = 8000; // ms before a glance returns to rest
  const EAR_ROOM = 130; // px kept free on each side while an ear can show
  const CARDS = ['notification', 'card_pending'];
  // Read before the demo starts: the Earlier section. Invented.
  const EARLIER = [
    { icon: 'package', from: 'Updates ready', text: '12 packages, restart when you can', where: 'System', when: '5 min ago' },
    { icon: 'calendar', from: 'Design review moved', text: 'Now at 14:00, Google Meet', where: 'Calendar', when: '20 min ago' },
  ];

  const S = { pending: [], earlier: EARLIER.slice(), today: EARLIER.length, next: 0, app: false, ears: 0, temp: null, held: false, idle: 0 };
  const { island, stage, fit } = stageIsland('isla-notification', 440, { fit: (w) => scaleFor(w) });
  const status = $('#notification-status');
  const buttons = { message: $('#notify-message'), app: $('#notify-app'), pending: $('#notify-pending') };
  const say = (text) => (status.textContent = text);

  function scaleFor(w) {
    const room = stage.clientWidth - 16;
    const extra = S.app || S.ears ? 2 * EAR_ROOM : 0;
    return Math.max(0.4, Math.min(1, room / (w + 18 + extra)));
  }
  const restName = () => (S.app ? 'spotify' : 'compact');
  const busy = () => S.app || CARDS.includes(island.current);

  // A temporary glance paged away (or replaced) waits in Pending.
  function tempToPending() {
    const t = S.temp;
    S.temp = null;
    if (t) addPending(t.m);
  }
  function show(name) {
    clearTimeout(S.idle);
    if (name !== 'glance_notification') tempToPending();
    island.show(name);
    if (name === 'glance_pending') S.idle = setTimeout(idleReturn, IDLE);
  }
  function idleReturn() {
    if (S.held) S.idle = setTimeout(idleReturn, 1000);
    else if (island.current === 'glance_pending') show(restName());
  }
  function rest() {
    show(restName());
    const waiting = S.pending.length ? `${S.pending.length} waiting in Pending.` : 'Nothing pending.';
    say(`Back to rest. ${waiting}`);
  }

  // The next sample message, fresh each time so one can wait twice.
  function nextMessage() {
    return Object.assign({}, SAMPLE.messages[S.next++ % SAMPLE.messages.length], { when: 'now' });
  }
  function definePending() {
    island.define('glance_pending', { pending: S.pending });
    island.refit('glance_pending');
  }
  function addPending(m) {
    S.pending.unshift(m);
    S.today++;
    definePending();
  }

  // Passive: the message takes the pill as a temporary glance for 5 s
  // (held while the pointer is on it), then waits in Pending.
  function asGlance(m) {
    tempToPending();
    island.define('glance_notification', { message: m });
    show('glance_notification');
    S.temp = { m, left: DWELL };
    say(`${m.from} wrote on ${m.where}. Click the glance to reply; hovering holds it.`);
    Ticker.add(dwell);
  }
  function dwell(dt) {
    const t = S.temp;
    if (!t || island.current !== 'glance_notification') return false;
    if (!S.held) t.left -= dt * 1000;
    island.views.glance_notification.tick(t.left / DWELL);
    if (t.left > 0) return true;
    tempToPending();
    show('glance_pending');
    say(`${t.m.from}'s message went to Pending.`);
    return false;
  }

  // Busy: an ear beside the island, and Pending at once.
  function asEar(m) {
    addPending(m);
    S.ears++;
    island.refitScale();
    ear(island, {
      app: m.app,
      who: m.from,
      label: `New message from ${m.from}, ${m.where}. Open it`,
      onOpen: () => open(m),
      onGone: () => {
        S.ears--;
        island.refitScale();
      },
    });
    say(`${m.from} wrote while ${S.app ? 'Spotify is' : 'a card is'} open: an ear, and it waits in Pending.`);
  }
  function arrive() {
    const m = nextMessage();
    if (busy()) asEar(m);
    else asGlance(m);
  }

  // The notification card with Reply; replying or reading marks it read.
  function open(m) {
    S.temp = null;
    const at = S.pending.indexOf(m);
    if (at >= 0) S.pending.splice(at, 1);
    definePending();
    const done = (text) => {
      S.earlier.unshift(m);
      show(restName());
      say(text);
    };
    island.define('notification', {
      notification: { app: m.app, summary: m.where === 'WhatsApp' ? m.from : `${m.from}, ${m.where}`, body: m.text, when: m.when, actions: ['Reply', 'Mark as read'] },
      interactive: true,
      onAction: () => done(`Marked as read. ${S.pending.length} pending.`),
      reply: {
        placeholder: `Reply to ${m.from}`,
        onSend: () => (say('Sending'), wait(reduced() ? 300 : 900).then(() => true)),
        onSent: () => done(`Sent. The reply went out through ${m.app === 'slack' ? 'Slack' : 'WhatsApp'}, and the card tucked back in.`),
      },
    });
    show('notification');
    say(`${m.from}'s message is open. Reply, type and press Enter.`);
  }

  function openCard() {
    island.define('card_pending', {
      pending: S.pending,
      earlier: S.earlier,
      today: S.today,
      onOpen: open,
      onClose: rest,
      onMarkAll: () => {
        S.earlier = S.pending.concat(S.earlier);
        S.pending = [];
        definePending();
        openCard();
        say('All read. Pending is empty.');
        const close = $('.is-shown .i-pc-close', island.body);
        if (close) close.focus({ preventScroll: true });
      },
    });
    show('card_pending');
    say(`Pending: ${S.pending.length} waiting, then Earlier.`);
  }
  function showPending() {
    if (!S.pending.length || island.current === 'glance_pending') openCard();
    else {
      show('glance_pending');
      say(`${S.pending.length} pending. Click it to open the list.`);
    }
  }

  // Open an app first: Spotify fills the island, then a message arrives.
  function toggleApp() {
    S.app = !S.app;
    buttons.app.setAttribute('aria-pressed', String(S.app));
    buttons.app.textContent = S.app ? 'Close the app' : 'Open an app first';
    show(restName());
    if (!S.app) return rest();
    say('Spotify is open. A message is on its way.');
    setTimeout(() => S.app && island.current === 'spotify' && arrive(), reduced() ? 600 : 1400);
  }

  // Clicks on the glance rows; Esc closes a card.
  function press(e) {
    if (island.current === 'glance_notification' && S.temp) open(S.temp.m);
    else if (island.current === 'glance_pending') openCard();
    else return;
    e.preventDefault();
  }
  island.body.tabIndex = 0;
  island.body.setAttribute('role', 'group');
  island.body.setAttribute('aria-label', 'Isla, the notifications demo');
  island.body.addEventListener('click', press);
  island.body.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && CARDS.includes(island.current)) {
      rest();
      island.body.focus({ preventScroll: true });
    } else if ((e.key === 'Enter' || e.key === ' ') && e.target === island.body) press(e);
  });
  const hold = (on) => () => (S.held = on);
  island.body.addEventListener('pointerenter', hold(true));
  island.body.addEventListener('pointerleave', hold(false));
  island.body.addEventListener('focusin', hold(true));
  island.body.addEventListener('focusout', hold(false));

  island.define('compact', { minimal: true, time: now(), music: false });
  island.define('spotify', { track: TRACKS.eventually });
  definePending();
  island.show('compact');
  fit();
  stages.push(() => {
    island.refitScale();
    island.settle();
  });
  buttons.message.addEventListener('click', arrive);
  buttons.app.addEventListener('click', toggleApp);
  buttons.pending.addEventListener('click', showPending);
  onceVisible(stage, () => {
    if (!reduced()) setTimeout(() => island.current === 'compact' && !S.next && arrive(), 900);
  });
})();
