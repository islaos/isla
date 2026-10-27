// Tier B previews of the Control center's pages, media keys, Night light and Game mode, and the drawn card view (ex_page) the system and session previews share.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { Views, h, glyph, rv } = window.Isla;

  const H = (t, c, k) => h(t, c, k.filter((x) => x));
  const g = (n, c) => (n ? glyph(n, c) : h('span', c));
  const two = (t, s) => H('div', 'i-cc-heading', [h('b', null, t), s && h('span', null, s)]);
  const btn = (t, c) => h('span', 'i-cc-chip ' + (c || ''), t);
  const bar = (v) => {
    const b = h('span', 'xs-bar');
    b.style.setProperty('--v', v + '%');
    return b;
  };

  // A card's pieces, each `[kind, ...args]`.
  const B = {
    h: (n, t, s, e) => H('div', 'i-cc-head', [h('span', 'i-cc-badge', g(n)), two(t, s), e && btn(e)]),
    l: (t, e) => H('div', 'xs-label', [t, e && btn(e)]),
    g: (...k) => h('div', 'i-cc-group ' + (typeof k[0] === 'string' ? k.shift() : ''), list(k)),
    r: (n, t, s, e, c) => H('div', 'xs-row ' + (c || ''), [g(n), two(t, s), e === !!e ? h('i', 'xs-sw ' + (e ? 'on' : '')) : e && h('span', 'xs-end', e)]),
    s: (n, v, e) => h('div', 'i-cc-slide', [g(n, 'i-cc-slide-glyph'), bar(v), h('span', 'xs-end', e || v + '%')]),
    p: (t, c, n) => H('p', 'xs-p ' + (c || ''), [n && g(n), t]),
    b: (ls, c) => h('div', 'xs-btns', ls.map((t, i) => btn(t, i === ls.length - 1 && c))),
    f: (t, d, lock) => H('div', 'xs-field ' + (d ? 'on' : ''), [lock && g('lock'), d ? '\u2022'.repeat(d) : t, lock && h('span', 'xs-go', g('chevron_right'))]),
    t: (t) => h('div', 'xs-toast', t),
    m: (bs) => h('div', 'xs-big', bs.map(([n, t, on]) => h('span', 'xs-bb ' + (on ? 'on' : ''), [g(n), t]))),
    k: (ts) => h('div', 'xs-tiles', ts.map(([n, t, v, c, w]) => h('div', 'xs-tile', [h('div', 'xs-th', [g(n), t, h('b', null, v)]), bar(w), h('span', 'xs-cap', c)]))),
    o: (n, t, s) => H('div', 'xs-osd', [g(n), h('b', null, t), s && h('span', null, s)]),
    d: () => h('i', 'xs-dot'),
    x: (n) => n,
  };
  const list = (k) => k.filter(Boolean).map((it) => B[it[0]](...it.slice(1)));

  // A card from `k`, or `k` drawn into the view `base` after its element `at`.
  Views.ex_page = (d) => {
    if (d.base) {
      const v = Views[d.base](d);
      v.el.querySelector(d.at).after(...list(d.k));
      return v;
    }
    const el = h('div', 'i-view-inner ' + (d.cls || ''), rv(h('div', 'i-cc', list(d.k)), 40, '0.96'));
    return { el, w: d.w || 420, h: d.h, pad: d.pad, radius: d.r || 34 };
  };

  // The Power page: `p` Performance, `held` by Game mode, `s` the button pressed.
  const back = (t, s) => ['h', 'chevron_left', t, s];
  const SESSION = [['lock', 'Lock'], ['sleep', 'Suspend'], [0, 'Log out'], ['restart', 'Restart'], ['power', 'Shut down']];
  Views.ex_power = (d) =>
    Views.ex_page({
      k: [
        back('Power', d.p ? 'Performance' : 'Balanced'),
        ['g', ['l', 'Power mode'], ['m', [[0, 'Power saver'], ['balanced', 'Balanced', !d.p], ['speedometer', 'Performance', d.p]]], ['p', d.held ? 'Held at Performance by Game mode.' : d.p ? 'Full clocks for games and builds. The GPU stays awake.' : 'The default for daily work.', 0, d.held && 'gamepad']],
        ['g', ['l', 'Session'], ['m', SESSION.map((b, i) => [b[0], b[1], i === d.s])]],
      ],
    });

  // A step: `data` (or what it returns) on the island as `name`.
  const S = (data, say, hold, name) => (ctx) => {
    ctx.island.define(name || 'x-sys', Object.assign({ view: 'ex_page' }, typeof data === 'function' ? data() : data));
    ctx.island.show(name || 'x-sys');
    if (say) ctx.say(say);
    return hold || 2000;
  };
  const cc = (say, state) => S({ view: 'control', state }, say, 1500, 'x-cc');
  const on = (ids, say) => (ctx) => {
    ids.forEach((id) => ctx.island.views['x-cc'].set(id, true));
    ctx.say(say);
    return 2200;
  };

  const sound = (o, toast) => ({ k: [back('Sound', o), ['g', ['l', 'Output'], ['r', 'speaker', o], ['s', 'volume_high', 62]], ['g', ['l', 'App volumes'], ['r', 'spotify', 'Spotify', 0, '70%']], toast && ['t', 'Sound plays on ' + o]] });
  X.script('sound', [cc('The volume row opens **Sound**.'), S(sound('Studio speakers')), S(sound('Headphones', 1), 'The sound moves.', 2400)]);

  const network = (c) => ({
    k: [
      back('Network', 'Wired, 1 Gb/s'),
      ['g', ['r', 0, 'Wired', 'Connected, 1 Gb/s, enp6s0', true, 'on']],
      [
        'g',
        ['r', 'wifi', 'Wi-Fi', 'Connected to ' + (c ? 'Harbor Guest' : 'Casa Alta'), true, 'on'],
        ['r', 'wifi', c ? 'Harbor Guest' : 'Casa Alta', 'Connected', 0, 'on'],
        ['l', 'Known networks'],
        c && ['r', 'wifi', 'Casa Alta', 'Saved, WPA2'],
        ['r', 'wifi', 'Lumen Cafe', 'Saved, open network'],
        !c && ['l', 'Other networks'],
        !c && ['r', 'wifi', 'Harbor Guest', 'WPA3'],
        !c && ['f', 'Password', 10],
        !c && ['b', ['Cancel', 'Connect'], 'pri'],
      ],
      c && ['t', 'Connected to Harbor Guest'],
    ],
  });
  X.script('network', [cc('The Wi-Fi tile opens **Network**.'), S(network(), 'A password opens in place.', 2400), S(network(1), 0, 2400)]);

  const bt = (paired) => ({
    k: [
      back('Bluetooth', '2 connected'),
      ['g', ['r', 'bluetooth', 'Bluetooth', 'Visible as "islabox" while this page is open', true, 'on'], ['l', 'My devices'], ['r', 'headphones', 'Studio buds', 'Connected', 0, 'on'], paired && ['r', 'speaker', 'Pebble speaker', 'Paired']],
      ['g', ['l', 'Other devices', paired ? 'Scan' : 'Scanning'], !paired && ['r', 'speaker', 'Pebble speaker', 0, 'Pair']],
      paired && ['t', 'Paired with Pebble speaker'],
    ],
  });
  X.script('bluetooth', [
    cc('The Bluetooth tile opens its page.'),
    S(bt(), 0, 1600),
    S({ k: [['h', 'bluetooth', 'Pair with Pebble speaker?', 'It asks to pair without a code. If you did not start this, decline.'], ['b', ['Decline', 'Accept'], 'pri'], ['p', 'Declines by itself in 30 s.']] }, 0, 1800),
    S(bt(1), 0, 2000),
  ]);

  const display = (lvl, night) => ({
    k: [
      back('Display', night ? 'Night light on' : '2 monitors'),
      ['g', ['l', 'Brightness, per monitor over DDC/CI'], ['r', 'monitor', 'Main monitor', 'DP-2, 2560x1440, 155 Hz'], ['s', 'brightness', lvl], ['r', 'monitor', 'Second monitor', 'HDMI-A-1, 1920x1080, 60 Hz'], ['s', 'brightness', 60]],
      ['g', ['r', 'sun_thermometer', 'Night light', night ? 'On until 06:12' : 'Turns on at sunset, 18:42', !!night, night && 'on'], ['s', 'sun_thermometer', 45, '3800 K']],
    ],
  });
  X.script('display', [cc('The brightness row opens **Display**.'), S(display(74), 0, 1600), S(display(40), 'One slider per monitor.', 2400)]);

  X.script('night', [cc('The **Night light** tile.'), (ctx) => (on(['night'], 'The screen turns warmer.')(ctx), ctx.set('warm', true), 2400), S(display(74, 1), 0, 2400)]);

  X.script('media-keys', [
    S({ view: 'volume', level: 0.48 }, 'The volume keys show the level.', 1400, 'x-vol'),
    (ctx) => (ctx.island.views['x-vol'].setLevel(0.66), 1600),
    S({ k: [['o', 'microphone_off', 'Microphone muted', 'USB microphone']], w: 'fit', pad: 36, h: 40, r: 20, cls: 'xs-pill' }, 'The microphone key mutes it.', 2200),
  ]);

  const power = (p, held, say) => S({ view: 'ex_power', p, held }, say);
  X.script('power-mode', [cc('The Power mode tile opens **Power**.', { power: false }), power(), power(1)]);

  X.script('game', [
    cc('The **Game mode** tile.', { power: false }),
    on(['game', 'dnd', 'power'], 'Do not disturb and Performance come on.'),
    power(1, 1),
    S({ view: 'compact', minimal: true }, 'The pill stays minimal, no animations or blur.', 1600, 'x-min'),
  ]);
})();
