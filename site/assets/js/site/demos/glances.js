// The glances demo: the pill's carousel with cards, quick actions, edit mode and live bubbles, on sample data.
(function () {
  'use strict';

  const { Deck, reduced } = window.Isla;
  const { $, $$, SAMPLE, stageIsland, stages, today, wait } = window.IslaSite;

  const status = $('#glances-status');
  const say = (text) => {
    status.textContent = text;
  };

  // One sample object for every glance; the demo changes its own copies.
  const track = Object.assign({}, SAMPLE.song.track);
  const data = Object.assign({}, SAMPLE, {
    time: '13:42',
    track,
    at: track.pos,
    playing: true,
    upNext: 'Paper Lanterns',
    timer: Object.assign({ running: true }, SAMPLE.timer),
    weather: Object.assign({ low: '14°', high: '22°', chance: '80%', updated: '12 min ago' }, SAMPLE.weather),
    onJoin: (e) => say('Joining ' + e.title + ' in Google Meet'),
    onOpenApp: () => say('Open the calendar: Super+Shift+C opens the full calendar'),
  });

  // The Home panel: the island's own panel with sample history.
  const panel = () => ({
    time: data.time,
    date: today(),
    track,
    music: true,
    temp: data.weather.temp,
    weatherIcon: data.weather.icon,
    history: SAMPLE.messages.map((m, i) => ({ app: m.app, summary: m.from, body: m.text, time: 5 + i * 7 + ' min ago' })),
  });

  const host = $('#isla-glances');
  const stageEl = host.closest('.stage');
  const room = () => stageEl.clientWidth - 16;
  // Wide states (edit mode) shrink to fit; the rest keep the card's scale.
  const fitFor = (w) => Math.max(0.4, Math.min(1, room() / (Math.max(w, 420) + 18)));
  const { island, stage, fit } = stageIsland('isla-glances', 420, { fit: fitFor });

  let touched = false;
  const deck = new Deck(island, {
    data,
    say,
    panel,
    maxBubbles: () => (stage.clientWidth < 640 ? 1 : 2),
    onInput: () => (touched = true),
  });
  fit();
  stages.push(() => {
    island.refitScale();
    island.settle();
    deck.remeasure();
  });

  // The figcaption hints double as buttons for keyboard users.
  const actions = {
    next: () => deck.next(),
    open: () => {
      if (deck.openKind || deck.bubbles.card) return deck.closeCard();
      deck.closeAll();
      deck.activate();
    },
    actions: () => {
      if (deck.menu.open) return deck.menu.close(true);
      deck.edit.apply();
      deck.menu.show(deck.openKind || deck.pager.aimed.kind, null, true);
    },
    edit: () => (deck.edit.on ? deck.edit.apply() : deck.enterEdit('chip')),
    bubble: () => deck.popOut(),
  };
  $$('[data-glances]', stage).forEach((b) =>
    b.addEventListener('click', () => {
      deck.interact();
      actions[b.dataset.glances]();
    })
  );

  // Live content: the timer counts down, the song (and its lyrics) plays.
  // It only runs while the stage is on screen.
  function tick() {
    const t = data.timer;
    if (t.running !== false && !t.done && t.left > 0) {
      t.left -= 1;
      if (!t.left) {
        Object.assign(t, { done: true, running: false });
        say(t.label + ' done');
      }
      deck.refresh('timer');
    }
    if (data.stopwatch && data.stopwatch.running) {
      data.stopwatch.at += 1;
      deck.refresh('timer');
    }
    if (data.playing !== false) {
      const lines = SAMPLE.song.lines;
      track.pos = track.pos >= lines[lines.length - 1].at + 5 ? lines[0].at - 2 : track.pos + 1;
      data.at = track.pos;
      deck.refresh('media');
      deck.refresh('lyrics');
    }
  }
  let clock = 0;
  new IntersectionObserver(([entry]) => {
    clearInterval(clock);
    if (entry.isIntersecting) clock = setInterval(tick, 1000);
  }).observe(stage);

  // A short hint once: the pill pages to Calendar and back, unless the
  // visitor touches it first. Not under reduced motion.
  async function hint() {
    if (reduced()) return;
    await wait(1200);
    if (touched) return;
    deck.pager.go(deck.indexOf('calendar'));
    await wait(1800);
    if (!touched) deck.pager.go(deck.indexOf('home'));
  }
  window.IslaSite.onceVisible(stage, hint);
})();
