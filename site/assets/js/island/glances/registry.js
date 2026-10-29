// Registers Home, Calendar, Timer, Media and Weather in Isla.Glances: their rows, cards, bubble minis and quick actions.
(function () {
  'use strict';

  const { Glances, h, glyph, art, waveform } = window.Isla;
  const P = window.IslaParts.glance;

  // A row of quick actions: `run(deck)` may return what to announce;
  // `keep` rows (toggles, steppers) leave the card open.
  const act = (icon, label, run, more) => Object.assign({ icon, label, run }, more);

  Glances.home = {
    label: 'Home',
    icon: 'monitor',
    row: 'glance_home',
    card: null,
    mini: () => null,
    head: (d) => ({ icon: 'monitor', text: 'Home, ', bold: P.clock(d) }),
    actions: (d) => [
      act('pencil', 'Edit glances', (deck) => deck.enterEdit('menu')),
      act(d.dnd ? 'bell_off' : 'bell_outline', 'Do not disturb', () => {
        d.dnd = !d.dnd;
        P.changed(d, 'home');
        return d.dnd ? 'Do not disturb on' : 'Do not disturb off';
      }, { on: !!d.dnd, keep: true }),
      act('pin', 'Pin expanded pill', () => {
        d.pinned = !d.pinned;
        P.changed(d, 'home');
        return d.pinned ? 'Expanded pill pinned' : 'Expanded pill unpinned';
      }, { on: !!d.pinned, keep: true }),
      // The shell opens the Settings app at Island settings, which this
      // page has no view of; it says so.
      act('island', 'Island settings', () => 'Settings opens at Island settings (Super+Shift+,)'),
    ],
  };

  Glances.calendar = {
    label: 'Calendar',
    icon: 'calendar_today',
    row: 'glance_calendar',
    card: 'card_calendar',
    mini: (d) => h('span', 'g-mini', [glyph('calendar_today', 'i-dim'), h('b', 'i-accent g-tnum', (P.pick(d, 'next') || {}).time)]),
    head: (d) => {
      const n = P.pick(d, 'next') || {};
      return { icon: 'calendar_today', text: 'Next: ', bold: n.time, tail: ' ' + n.title + ', ' + (d.lead || 'in 18 min') };
    },
    actions: (d) => {
      const n = P.pick(d, 'next') || {};
      return [
        act('video', 'Join: ' + n.title, () => 'Joining ' + n.title + ' in Google Meet', { hint: 'Super+Alt+J', on: true }),
        act('copy', 'Copy Meet link', () => 'Meet link copied'),
        act('alarm', 'Snooze reminder', () => 'Reminder snoozed 5 min', { hint: '5 min' }),
        act('calendar_month', 'Open calendar', (deck) => {
          deck.open('calendar');
          return 'Calendar open';
        }, { hint: 'Super+Shift+C' }),
      ];
    },
  };

  function timerMini(d) {
    const ring = P.ring(16, 1, 'g-ring-sm');
    const bell = glyph('bell_ring', 'i-accent');
    const face = h('b', 'g-tnum');
    const el = h('span', 'g-mini', [ring, bell, face]);
    el.update = (nd) => {
      const t = P.timerOf(nd);
      ring.style.display = t.done ? 'none' : '';
      bell.style.display = t.done ? '' : 'none';
      ring.set(t.total ? t.left / t.total : 0);
      face.textContent = P.mmss(t.left);
      return false;
    };
    el.update(d);
    return el;
  }

  function timerActions(d) {
    const t = P.timerOf(d);
    if (t.done) {
      return [
        act('stop', 'Stop the alarm', () => P.timer.reset(d)),
        act('plus', '+1 min', () => P.timer.add(d)),
        act('restart', 'Repeat 5 min', () => P.timer.start(d, 5)),
      ];
    }
    if (t.idle) {
      return [5, 10, 25].map((m, i) => act('play', (i ? '' : 'Start ') + m + ' min', () => P.timer.start(d, m), m === 25 ? { hint: 'Pomodoro' } : {}));
    }
    const run = P.running(t);
    return [
      act(run ? 'pause' : 'play', run ? 'Pause' : 'Resume', () => P.timer.toggle(d), { keep: true }),
      act('plus', '+1 min', () => P.timer.add(d), { keep: true }),
      act('restart', 'Reset', () => P.timer.reset(d), { hint: P.mmss(t.total) }),
    ];
  }

  Glances.timer = {
    label: 'Timer',
    icon: 'timer',
    row: 'glance_timer',
    card: 'card_timer',
    mini: timerMini,
    // Live: the idle return never pulls a running or ringing timer away.
    live: (d) => {
      const t = P.timerOf(d);
      return P.running(t) || !!t.done;
    },
    head: (d) => {
      const t = P.timerOf(d);
      if (t.done) return { icon: 'bell_ring', text: t.label + ' ', bold: 'done' };
      return { icon: 'timer', text: t.label + ', ', bold: P.mmss(t.left), tail: P.running(t) ? ' left' : ' (paused)' };
    },
    actions: timerActions,
  };

  function mediaMini(d) {
    const t = P.pick(d, 'track') || {};
    const wave = waveform();
    const el = h('span', 'g-mini', [art(t.tone, 20, 10), wave]);
    el.update = (nd) => {
      wave.classList.toggle('g-paused', !P.playing(nd));
      return false;
    };
    el.update(d);
    return el;
  }

  Glances.media = {
    label: 'Media',
    icon: 'music',
    row: 'glance_media',
    card: 'card_media',
    mini: mediaMini,
    head: (d) => ({ icon: 'music', text: 'Now playing: ', bold: (P.pick(d, 'track') || {}).title }),
    actions: (d) => [
      act(P.playing(d) ? 'pause' : 'play', P.playing(d) ? 'Pause' : 'Play', () => P.media.toggle(d), { keep: true }),
      act(d.liked ? 'heart' : 'heart_outline', d.liked ? 'Liked' : 'Like', () => P.media.like(d), { keep: true, on: !!d.liked }),
    ],
  };

  Glances.weather = {
    label: 'Weather',
    icon: 'partly_cloudy',
    row: 'glance_weather',
    card: 'card_weather',
    mini: (d) => {
      const w = P.pick(d, 'weather') || {};
      return h('span', 'g-mini', [glyph(w.icon || 'cloudy'), h('b', 'g-tnum', w.temp)]);
    },
    head: (d) => {
      const w = P.pick(d, 'weather') || {};
      return { icon: w.icon || 'cloudy', text: w.temp + ', ', bold: w.condition };
    },
    actions: (d) => [
      act('refresh', 'Refresh', () => {
        d.weather = Object.assign({}, P.pick(d, 'weather'), { updated: 'just now' });
        return 'Weather updated just now';
      }, { hint: (P.pick(d, 'weather') || {}).updated || '12 min ago' }),
      act('open', 'Open forecast', (deck) => {
        deck.open('weather');
        return 'Forecast open';
      }),
    ],
  };
})();
