// The Home glance's forms: the resting pill, the expanded pill (the user's modules) and the workspace flash (gestures SPEC 2.1).
(function () {
  'use strict';

  const { Views, h, glyph, art, waveform, workspaceStrip } = window.Isla;
  const P = window.IslaParts.glance;

  const workspaces = (d) => (d && d.workspaces) || [1, 2, 3, 4].map((n) => ({ label: n }));

  // "Expanded pill shows": clock, media, next event, weather, workspaces,
  // network and sound, in the order the user chose.
  const MODULES = {
    clock: (d) => h('b', 'g-mod g-tnum', P.clock(d)),
    media: (d) => {
      const t = P.pick(d, 'track') || {};
      return h('span', 'g-mod', [art(t.tone, 20, 10), h('span', 'g-clip', t.title), waveform()]);
    },
    event: (d) => {
      const n = P.pick(d, 'next') || {};
      return h('span', 'g-mod', [glyph('calendar_today', 'i-dim'), h('b', 'i-accent g-tnum', n.time), h('span', 'g-clip', n.title)]);
    },
    weather: (d) => {
      const w = P.pick(d, 'weather') || {};
      return h('span', 'g-mod', [glyph(w.icon || 'cloudy', 'i-dim'), h('span', null, w.temp)]);
    },
    status: () => h('span', 'g-mod g-mod-status', [glyph('wifi'), glyph('volume_high'), glyph('bluetooth_connect')]),
  };

  // The user's modules in order, 10 px apart with 3 px dots between them.
  Views.glance_home_expanded = (d) => {
    const names = ((d && d.modules) || ['clock', 'event', 'weather']).filter((m) => MODULES[m] || m === 'workspaces');
    let strip = null;
    const parts = [];
    names.forEach((m, i) => {
      if (i) parts.push(h('i', 'g-sep'));
      if (m === 'workspaces') {
        strip = workspaceStrip({ items: workspaces(d), active: (d && d.active) || 0 });
        parts.push(strip);
      } else parts.push(MODULES[m](d));
    });
    const view = P.row('g-home-exp', parts);
    view.strip = strip;
    return view;
  };

  // A workspace switch flashes the strip beside the clock for 1.2 s.
  Views.glance_home_flash = (d) => {
    const strip = workspaceStrip({ items: workspaces(d), active: (d && d.active) || 0 });
    const view = P.row('g-home-flash', [strip, h('b', 'g-tnum', P.clock(d))]);
    view.strip = strip;
    return view;
  };

  // Home in the carousel: the minimal pill, or the expanded pill while it
  // is pinned (Pin expanded pill, Super+I).
  Views.glance_home = (d) =>
    d && d.pinned ? Views.glance_home_expanded(d) : Views.compact(Object.assign({ music: P.playing(d) }, d, { minimal: true }));
})();
