// Settings, Island settings: the island's own settings card by card, from Appearance and Size to Demo mode and the glances' order (shell/settings/body/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const P = window.IslaParts;
  const st = P.st;

  const MODULES = [['date', 'Date'], ['clock', 'Clock'], ['media', 'Media'], ['event', 'Next event'], ['weather', 'Weather'], ['workspaces', 'Workspaces'], ['status', 'Network and sound']];
  const GLANCES = [['home', 'Home'], ['agents', 'Agents'], ['calendar', 'Calendar'], ['timer', 'Timer'], ['media', 'Media'], ['lyrics', 'Lyrics'], ['weather', 'Weather'], ['vpn', 'VPN'], ['tailscale', 'Tailscale'], ['system', 'System'], ['nixos', 'NixOS'], ['notes', 'Notes']];
  // The swatches of Light, Dark and Palette (themes/themes.css).
  const THEMES = {
    light: [['light', 'Light', ['#eff1f5', '#e5e7ed', '#333547', '#0160c2']], ['palette', 'Palette', ['#f8f2fb', '#efe8f3', '#1f1a24', '#754fb7']]],
    dark: [['dark', 'Dark', ['#000000', '#1f1f1f', '#ffffff', '#49a2fe']], ['palette', 'Palette', ['#2a2433', '#332c3d', '#f5f1f9', '#c8a6ff']]],
  };

  const defaults = () => ({
    lightTheme: 'light', darkTheme: 'dark', ui: 1, text: 1, notice: 1, hover: 'expand', pinned: false,
    expandWith: ['date', 'clock', 'media', 'weather'], workspaces: true, wsNumber: false, idle: 8000, sync: 'monitor',
    trackPeek: true, reduced: false, demo: false, demoMusic: false, pill: ['home', 'calendar', 'timer', 'media', 'weather'],
  });

  const pct = (values) => values.map((v) => [v, Math.round(v * 100) + '%']);

  function themeChips(c, p, variant) {
    const key = variant + 'Theme';
    const chips = THEMES[variant].map(([id, name, colors]) => {
      const sw = P.themeSwatch ? P.themeSwatch(colors) : null;
      const b = st.button('st-theme' + (p[key] === id ? ' is-on' : ''), [sw, h('span', null, name)], () => {
        p[key] = id;
        c.redraw();
      }, 'theme-' + variant + id);
      b.setAttribute('aria-pressed', String(p[key] === id));
      return b;
    });
    return h('div', 'st-chips', chips);
  }

  function appearance(c, p) {
    const look = P.stLook(c);
    const mode = st.seg('Appearance', [['auto', 'Automatic'], ['light', 'Light'], ['dark', 'Dark']], look.appearance, (v) => P.stSetMode(c, v), 'isl-mode');
    const open = st.pill('Open', { small: true, glyph: 'folder_open', onClick: () => c.emit({ type: 'open-app', id: 'files', target: { path: '~/.config/isla/themes' } }) });
    return st.card([
      st.setRow({ title: 'Appearance', sub: 'Automatic follows the system (Super+Shift+T)', control: mode }),
      st.setRow({ title: 'Light theme', control: themeChips(c, p, 'light'), stacked: true }),
      st.setRow({ title: 'Dark theme', control: themeChips(c, p, 'dark'), stacked: true }),
      st.setRow({ title: 'Open themes folder', sub: 'Your own themes: JSON files, see docs/themes.md', control: open }),
    ]);
  }

  function size(p) {
    return st.card([
      st.setRow({ title: 'Interface size', sub: 'The whole island. Super+Alt+= and Super+Alt+- change it, Super+Alt+0 resets to 100%', stacked: true, control: st.seg('Interface size', pct([0.9, 1, 1.1, 1.25, 1.5]), p.ui, (v) => (p.ui = v), 'isl-ui') }),
      st.setRow({ title: 'Text size', sub: 'On top of the interface size', stacked: true, control: st.seg('Text size', pct([0.9, 1, 1.15, 1.3, 1.5]), p.text, (v) => (p.text = v), 'isl-text') }),
      st.setRow({ title: 'Notifications', sub: 'How much larger than the rest they open', stacked: true, control: st.seg('Notifications', [[1, 'Normal'], [1.2, 'Large'], [1.4, 'Larger']], p.notice, (v) => (p.notice = v), 'isl-notice') }),
    ]);
  }

  // ModuleChips.qml: an ordered multi-select; the number is the place.
  function modules(c, p) {
    return h('div', 'st-chips', MODULES.map(([id, label]) => {
      const at = p.expandWith.indexOf(id);
      return st.chip(label, { on: at >= 0, place: at + 1, key: 'mod-' + id, onClick: () => {
        p.expandWith = at >= 0 ? p.expandWith.filter((x) => x !== id) : p.expandWith.concat(id);
        c.redraw();
      } });
    }));
  }

  const sw = (p, key, label) => st.toggle(label, p[key], (on) => (p[key] = on), 'isl-' + key).el;

  function behavior(c, p) {
    return [
      st.card([
        st.setRow({ title: 'On hover', sub: 'Clicking always opens', control: st.seg('On hover', [['none', 'Nothing'], ['expand', 'Expand']], p.hover, (v) => (p.hover = v), 'isl-hover') }),
        st.setRow({ title: 'Pin expanded pill', sub: 'Rest as the expanded pill, not the minimal one', control: sw(p, 'pinned', 'Pin expanded pill') }),
        st.setRow({ title: 'Expanded pill shows', sub: 'In the chosen order. Shows on hover (if on) and while pinned', control: modules(c, p), stacked: true }),
      ]),
      st.card([
        st.setRow({ title: 'Show workspaces on the island', sub: 'Off: they only show for 1.2 s when switching', control: sw(p, 'workspaces', 'Show workspaces on the island') }),
        st.setRow({ title: 'Only the number on the minimal pill', sub: 'Instead of the full strip', control: sw(p, 'wsNumber', 'Only the number on the minimal pill') }),
      ]),
      st.card([
        st.setRow({ title: 'Return to rest after', sub: 'With no input and the pointer off the island', stacked: true, control: st.seg('Return to rest after', [[5000, '5 s'], [8000, '8 s'], [15000, '15 s'], [30000, '30 s'], [0, 'Never']], p.idle, (v) => (p.idle = v), 'isl-idle') }),
        st.setRow({ title: 'Glances on monitors', control: st.seg('Glances on monitors', [['monitor', 'Each its own'], ['sync', 'Synced']], p.sync, (v) => (p.sync = v), 'isl-sync') }),
      ]),
      st.card([
        st.setRow({ title: 'Peek at the track on song change', sub: 'The new song shows in the pill for 3 s', control: sw(p, 'trackPeek', 'Peek at the track on song change') }),
        st.setRow({ title: 'Reduced motion', sub: 'No springs, slides or blur', control: sw(p, 'reduced', 'Reduced motion') }),
      ]),
    ];
  }

  function demo(c, p) {
    const demoSwitch = st.toggle('Demo mode', p.demo, (on) => {
      p.demo = on;
      c.redraw();
    }, 'isl-demo').el;
    const music = sw(p, 'demoMusic', 'Hide music too');
    music.disabled = !p.demo;
    return st.card([
      st.setRow({ title: 'Demo mode', sub: 'Hides messages, names, events and file names for screen recordings. Super+Alt+P', control: demoSwitch }),
      st.setRow({ title: 'Hide music too', sub: 'The song, its cover and lyrics, in demo mode', indent: true, off: !p.demo, control: music }),
    ]);
  }

  // GlancesSection.qml: the order as chips, Home only ones faded, and Edit,
  // which closes the app into the pill's edit mode.
  function glances(c, p) {
    const chips = h('div', 'st-chips', GLANCES.map(([id, label]) => st.chip(label, { faded: id !== 'home' && !p.pill.includes(id) })));
    const edit = st.pill('Edit', { small: true, glyph: 'pencil', onClick: () => c.emit({ type: 'feature', id: 'edit' }) });
    edit.setAttribute('aria-label', 'Edit glances');
    const head = h('div', 'st-glances-head', [h('span', 'st-set-text', [h('b', null, 'Glances'), h('span', null, 'Order, and which ones show in the pill; holding the pill also edits')]), edit]);
    return h('section', 'st-card is-glances', [head, chips]);
  }

  P.stPages.island = (c) => {
    const p = c.state('island', defaults);
    return st.page([appearance(c, p), size(p), ...behavior(c, p), demo(c, p), glances(c, p)]);
  };
})();
