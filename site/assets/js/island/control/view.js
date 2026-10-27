// The Control center (Super+C): its head, the nine quick toggles and the volume and brightness sliders.
(function () {
  'use strict';

  const { Views, G, h, glyph, rv } = window.Isla;

  // ControlTiles.qml's order. `on` and `off` are the state lines; a tile
  // with `glyphOff` swaps its glyph while off. Sample names are invented.
  const TILES = [
    { id: 'wifi', title: 'Wi-Fi', glyph: 'wifi', glyphOff: 'wifi_off', on: 'Casa Alta', off: 'Off' },
    { id: 'bluetooth', title: 'Bluetooth', glyph: 'bluetooth', glyphOff: 'bluetooth_off', on: '2 connected', off: 'Off' },
    { id: 'dnd', title: 'Do not disturb', glyph: 'bell_off', glyphOff: 'bell_outline', on: 'On', off: 'Off' },
    { id: 'night', title: 'Night light', glyph: 'sun_thermometer', on: 'Until 06:12', off: 'Off' },
    { id: 'power', title: 'Power mode', glyph: 'speedometer', glyphOff: 'balanced', on: 'Performance', off: 'Balanced' },
    { id: 'awake', title: 'Keep awake', glyph: 'coffee', on: 'For 1 h', off: 'Off' },
    { id: 'vpn', title: 'VPN', glyph: 'vpn_on', glyphOff: 'vpn_off', on: 'Portugal', off: 'Off' },
    { id: 'dark', title: 'Dark mode', glyph: 'theme_light_dark', on: 'On', off: 'Off' },
    { id: 'game', title: 'Game mode', glyph: 'gamepad', on: 'On', off: 'Off' },
  ];

  function tile(def, on, onToggle) {
    const icon = glyph(on || !def.glyphOff ? def.glyph : def.glyphOff, 'i-cc-glyph');
    const state = h('span', 'i-cc-state', on ? def.on : def.off);
    const main = h('button', 'i-cc-main', [icon, h('b', 'i-cc-title', def.title), state]);
    main.type = 'button';
    const chev = glyph('chevron_right', 'i-cc-chev');
    const el = h('div', 'i-cc-tile', [main, chev]);
    const set = (value) => {
      on = value;
      el.classList.toggle('is-on', on);
      main.setAttribute('aria-pressed', on ? 'true' : 'false');
      icon.textContent = G[on || !def.glyphOff ? def.glyph : def.glyphOff];
      state.textContent = on ? def.on : def.off;
    };
    set(on);
    main.addEventListener('click', () => {
      set(!on);
      onToggle(def.id, on);
    });
    return { el, set };
  }

  function slider(icon, label, value, link) {
    const input = h('input', 'i-cc-range');
    Object.assign(input, { type: 'range', min: 0, max: 100, value });
    input.setAttribute('aria-label', label);
    const paint = () => input.style.setProperty('--v', input.value + '%');
    input.addEventListener('input', paint);
    paint();
    const row = h('div', 'i-cc-slide', [glyph(icon, 'i-cc-slide-glyph'), input, h('span', 'i-cc-link', [link, glyph('chevron_right')])]);
    return { row, input };
  }

  // `d.state` maps tile ids to on; `d.onToggle(id, on)` and `d.onSlide(kind,
  // value)` report changes. `set(id, on)` flips a tile from outside.
  Views.control = (d) => {
    const state = Object.assign({ wifi: true, bluetooth: true, power: true, dark: true }, d.state || {});
    const tiles = {};
    const grid = h('div', 'i-cc-grid');
    TILES.forEach((def, i) => {
      const t = tile(def, !!state[def.id], (id, on) => d.onToggle && d.onToggle(id, on));
      rv(t.el, 60 + i * 14, '0.96');
      tiles[def.id] = t;
      grid.append(t.el);
    });
    const head = rv(
      h('div', 'i-cc-head', [
        h('span', 'i-cc-badge', glyph('tune')),
        h('div', 'i-cc-heading', [h('b', null, 'Control center'), h('span', 'i-dim', 'Super+C')]),
        h('span', 'i-cc-chip', [glyph('translate'), h('b', null, d.layout || 'US')]),
      ]),
      40
    );
    const volume = slider('volume_high', 'Volume', 62, 'Studio speakers');
    const light = slider('brightness', 'Brightness', 74, 'Both monitors');
    volume.input.addEventListener('change', () => d.onSlide && d.onSlide('volume', +volume.input.value));
    light.input.addEventListener('change', () => d.onSlide && d.onSlide('brightness', +light.input.value));
    const sliders = rv(h('div', 'i-cc-group', [volume.row, light.row]), 200, '0.96');
    const el = h('div', 'i-view-inner i-cc', [head, grid, sliders]);
    el.setAttribute('role', 'group');
    el.setAttribute('aria-label', 'Control center');
    return {
      el,
      w: 420,
      radius: 34,
      set(id, on) {
        if (tiles[id]) tiles[id].set(on);
      },
    };
  };
})();
