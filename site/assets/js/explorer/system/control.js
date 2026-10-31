// The Control center (Super+C) on the desk: its live tiles and sliders, each tile's page behind its chevron, and what the toggles change on the desk.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const desk = X.desk;

  // The tiles' state on the desk, both ways (ControlTiles.qml's ids).
  const TILE_STATE = { wifi: 'wifi', bluetooth: 'bluetooth', dnd: 'dnd', night: 'warm', awake: 'awake', vpn: 'vpn', dark: 'dark', game: 'game' };
  const TILE_PAGE = { wifi: 'network', bluetooth: 'bluetooth', night: 'display', power: 'power-mode', vpn: 'vpn', dark: 'dark', game: 'power-mode', dnd: null, awake: null };
  const ORDER = ['wifi', 'bluetooth', 'dnd', 'night', 'power', 'awake', 'vpn', 'dark', 'game'];
  const LINES = {
    warm: ['Night light warms the screen over two seconds.', 'Night light is off.'],
    dark: ['Dark mode: the island on pure black.', 'Light: everything light, the pill included. GTK and apps follow.'],
    game: ['Game mode: Do not disturb, the minimal pill and Performance; the wallpaper stops.', 'Game mode is off: everything is as it was.'],
    awake: ['Keep awake for 1 h: no lock, no monitors off.', 'Keep awake is off.'],
    vpn: ['Connected to NordVPN, Portugal.', 'VPN disconnected.'],
    wifi: ['Wi-Fi on, connected to Casa Alta.', 'Wi-Fi off; the wired network stays.'],
    bluetooth: ['Bluetooth on: Studio buds connected.', 'Bluetooth off.'],
  };

  const current = () => {
    const s = X.state;
    return { wifi: s.wifi, bluetooth: s.bluetooth, dnd: s.dnd, night: s.warm, power: s.profile === 'performance', awake: s.awake, vpn: s.vpn, dark: s.dark, game: s.game };
  };

  function toggle(id, on) {
    if (id === 'power') return X.set('profile', on ? 'performance' : 'balanced');
    X.set(TILE_STATE[id], on);
    const line = LINES[TILE_STATE[id]];
    if (line) X.say(line[on ? 0 : 1]);
  }

  // A chevron or a slider's link opens that page.
  function pageFrom(e) {
    const link = e.target.closest('.i-cc-link');
    if (link) return link.closest('.i-cc-slide').querySelector('input').getAttribute('aria-label') === 'Volume' ? 'sound' : 'display';
    const chev = e.target.closest('.i-cc-chev');
    if (!chev) return null;
    const tiles = Array.from(e.currentTarget.querySelectorAll('.i-cc-tile'));
    return TILE_PAGE[ORDER[tiles.indexOf(chev.closest('.i-cc-tile'))]] || null;
  }

  X.view('control', (ctx) => {
    const v = X.grow(ctx, 'x-control', {
      view: 'control',
      state: current(),
      onToggle: toggle,
      onSlide: (kind, value) => {
        X.set(kind, value);
        X.say(kind === 'volume' ? `Volume ${value}% on Studio speakers.` : `Brightness ${value}% on both monitors, over DDC/CI.`);
      },
    });
    v.el.querySelectorAll('.i-cc-chev, .i-cc-link').forEach((n) => {
      n.setAttribute('role', 'button');
      n.tabIndex = 0;
    });
    const open = (e) => {
      const page = pageFrom(e);
      if (!page) return;
      e.stopPropagation();
      X.open(page);
    };
    ctx.on(v.el, 'click', open);
    ctx.on(v.el, 'keydown', (e) => (e.key === 'Enter' || e.key === ' ') && open(e));
    ctx.say('Flip a tile or drag a slider; a chevron opens its page. **Night light** warms the desk, **Dark mode** off turns it light.');
  });

  // What the state changes on the desk itself.
  X.on('state', ({ key, value }) => {
    if (key === 'warm') desk.el.toggleAttribute('data-warm', value);
    if (key === 'dark') {
      if (value) delete desk.el.dataset.mode;
      else desk.el.dataset.mode = 'light';
    }
    if (key === 'game') {
      X.set('dnd', value);
      if (value) X.saved = X.state.profile;
      X.set('profile', value ? 'performance' : X.saved || 'balanced');
      desk.el.toggleAttribute('data-game', value);
    }
    if (key === 'demo') desk.el.toggleAttribute('data-demo', value);
  });
  X.state.profile = 'balanced';
})();
