// The glance rows the pill pages through: Calendar, Timer, Media and Weather (gestures SPEC 5).
(function () {
  'use strict';

  const { Views, h, glyph, rv, art, waveform } = window.Isla;
  const P = window.IslaParts.glance;

  // One element of intrinsic width, centred in the pill, 32 tall.
  function row(cls, children) {
    const line = rv(h('div', 'g-row ' + cls, children), 80, '0.94');
    return { el: h('div', 'i-view-inner', line), line, w: 'fit', h: 32, radius: 16 };
  }

  // Calendar glyph, the next time in accent, its title, "in 18 min" dim.
  Views.glance_calendar = (d) => {
    const next = P.pick(d, 'next') || { time: '14:00', title: 'Design review' };
    return row('g-row-calendar', [
      glyph('calendar_today', 'i-dim'),
      h('b', 'i-accent g-tnum', next.time),
      h('b', 'g-clip', next.title),
      h('span', 'i-dim', (d && d.lead) || 'in 18 min'),
    ]);
  };

  // Ring, mm:ss in accent, the label, and pause (running) or play; a bell
  // and "done" once it rings.
  Views.glance_timer = (d) => {
    const ring = P.ring(18, 1, 'g-ring-sm');
    const bell = glyph('bell_ring', 'i-accent');
    const face = h('b', 'i-accent g-tnum');
    const label = h('span');
    const state = glyph('pause', 'i-faint');
    const view = row('g-row-timer', [ring, bell, face, label, state]);
    view.update = (nd) => {
      const t = P.timerOf(nd);
      const done = !!t.done;
      ring.style.display = done ? 'none' : '';
      bell.style.display = done ? '' : 'none';
      ring.set(t.total ? t.left / t.total : 0);
      face.textContent = done ? 'done' : P.mmss(t.left);
      label.textContent = t.label;
      state.style.display = done ? 'none' : '';
      P.setGlyph(state, P.running(t) ? 'pause' : 'play');
    };
    view.update(d);
    return view;
  };

  // Art 20, the title, the artist dim, the wave (still while paused).
  Views.glance_media = (d) => {
    const t = P.pick(d, 'track') || {};
    const wave = waveform();
    const title = h('b', 'g-clip', t.title);
    const artist = h('span', 'i-dim g-clip', t.artist);
    const cover = art(t.tone, 20, 10);
    const view = row('g-row-media', [cover, title, artist, wave]);
    view.update = (nd) => {
      const nt = P.pick(nd, 'track') || t;
      title.textContent = nt.title;
      artist.textContent = nt.artist;
      cover.style.setProperty('--tone', nt.tone);
      wave.classList.toggle('g-paused', !P.playing(nd));
    };
    view.update(d);
    return view;
  };

  // Glyph, temperature, the condition and when the rain comes.
  Views.glance_weather = (d) => {
    const w = P.pick(d, 'weather') || {};
    const rain = w.rain ? w.rain.charAt(0).toLowerCase() + w.rain.slice(1) : '';
    return row('g-row-weather', [
      glyph(w.icon || 'cloudy'),
      h('b', 'g-tnum', w.temp),
      h('span', 'i-dim', [w.condition, rain].filter(Boolean).join(', ')),
    ]);
  };

  window.IslaParts.glance.row = row;
})();
