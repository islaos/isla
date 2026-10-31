// Settings, Appearance: light or dark, where the palette's colors come from with its swatches, that source's own choice, and the apps it recolors (shell/appearance/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const st = window.IslaParts.st;

  // services/palette/palettes.js: primary, secondary, tertiary, error and
  // surface of each built-in, per mode.
  const BUILTINS = {
    laguna: { name: 'Laguna', dark: ['#49a2fe', '#92ccff', '#fb9769', '#f45058', '#1e1e1e'], light: ['#1d6fd1', '#3a6a99', '#b8541f', '#c4313a', '#f3eee6'] },
    adw: { name: 'ADW', dark: ['#3584e4', '#1b467c', '#ffffff', '#c01c28', '#242424'], light: ['#3584e4', '#2e3436', '#2ec27e', '#e01b24', '#fafafa'] },
  };
  // The example ~/.config/isla/palette.json of docs/themes.md.
  const CUSTOM = { dark: ['#3584e4', '#1b467c', '#ffffff', '#c01c28', '#242424'], light: ['#3584e4', '#2e3436', '#2ec27e', '#e01b24', '#fafafa'] };
  // RecolorGroup.qml's targets (templates.js).
  const TARGETS = [
    ['hyprland', 'Hyprland borders', 'isla-colors.conf, applied live'],
    ['isla', 'Isla', 'colors.json, the island itself'],
    ['gtk', 'GTK and libadwaita', 'adw-gtk3 and the GNOME color scheme'],
    ['ghostty', 'Ghostty', 'terminal colors'],
    ['qt', 'Qt', 'qt6ct palette'],
    ['btop', 'btop', 'system monitor in the terminal'],
    ['kitty', 'kitty', 'terminal colors'],
    ['helix', 'Helix', 'editor theme'],
  ];

  const defaults = (s) => () => ({
    appearance: s.dark ? 'dark' : 'light',
    source: 'wallpaper',
    scheme: 'tonal-spot',
    builtin: 'laguna',
    recolor: { hyprland: true, isla: true, gtk: true, ghostty: true, qt: true, btop: true, kitty: false, helix: true },
  });

  const systemDark = () => !window.matchMedia || window.matchMedia('(prefers-color-scheme: dark)').matches;

  // matugen's read of the wallpaper: its four colors and one between two.
  function wallSwatches(c, p) {
    const W = window.IslaWall;
    const four = W && W.colors ? W.colors(c.s.wallpaper || 'tide', c.s.dark) : ['#21406a', '#5b7dac', '#1b2541', '#0a1424'];
    const out = four.slice();
    out.push(four[1]);
    return p.scheme === 'monochrome' ? out.map(grey) : out;
  }
  function grey(hex) {
    const n = parseInt(hex.slice(1), 16);
    const y = Math.round(0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255));
    return 'rgb(' + y + ',' + y + ',' + y + ')';
  }
  function swatches(c, p) {
    const mode = c.s.dark ? 'dark' : 'light';
    const colors = p.source === 'builtin' ? BUILTINS[p.builtin][mode] : p.source === 'custom' ? CUSTOM[mode] : wallSwatches(c, p);
    const el = h('div', 'st-swatches', colors.map((col) => {
      const sq = h('i');
      sq.style.background = col;
      return sq;
    }));
    el.setAttribute('aria-hidden', 'true');
    return el;
  }

  // Appearance's choice: Light and Dark set the desk, Automatic follows the
  // system's.
  function setMode(c, p, v) {
    p.appearance = v;
    const dark = v === 'auto' ? systemDark() : v === 'dark';
    c.s.dark = dark;
    c.emit({ type: 'theme', dark });
    c.redraw();
  }

  // AppearanceGroup.qml, shared with the Wallpaper section.
  function appearanceGroup(c) {
    const p = c.state('look', defaults(c.s));
    const lines = { wallpaper: 'Generated from the wallpaper with matugen', builtin: 'Isla, ' + BUILTINS[p.builtin].name, custom: 'Your file, ~/.config/isla/palette.json' };
    const mode = st.seg('Appearance', [['auto', 'Automatic'], ['light', 'Light'], ['dark', 'Dark']], p.appearance, (v) => setMode(c, p, v), 'look-mode');
    const from = st.seg('Colors from', [['wallpaper', 'Wallpaper'], ['builtin', 'Built-in'], ['custom', 'Custom']], p.source, (v) => {
      p.source = v;
      c.redraw();
    }, 'look-from');
    const items = [
      st.row({ glyph: 'theme_light_dark', title: 'Appearance', sub: 'Super+Shift+T switches; GTK and apps follow', end: [mode] }),
      st.row({ glyph: 'palette', title: 'Colors from', sub: lines[p.source], end: [from] }),
      swatches(c, p),
    ];
    if (p.source === 'wallpaper') {
      items.push(st.row({ title: 'Scheme', sub: 'How matugen reads the wallpaper', end: [st.seg('Scheme', [['tonal-spot', 'Tonal spot'], ['vibrant', 'Vibrant'], ['monochrome', 'Monochrome']], p.scheme, (v) => {
        p.scheme = v;
        c.redraw();
      }, 'look-scheme')] }));
    } else if (p.source === 'builtin') {
      items.push(st.row({ title: 'Palette', sub: "Isla's own palettes", end: [st.seg('Palette', Object.entries(BUILTINS).map(([id, b]) => [id, b.name]), p.builtin, (v) => {
        p.builtin = v;
        c.redraw();
      }, 'look-builtin')] }));
    } else {
      items.push(st.hint('Isla watches the file: an edit applies on save. Each mode takes the m-prefixed keys (mPrimary, mSurface, ...) or the keys of colors.json.'));
    }
    return st.group(items, 'is-look');
  }

  function recolorGroup(c) {
    const p = c.state('look', defaults(c.s));
    const rows = TARGETS.map(([id, title, sub]) => st.switchRow({ title, sub, on: p.recolor[id], key: 'recolor-' + id, onChange: (on) => (p.recolor[id] = on) }));
    return st.group([st.caption('Recolor apps with the palette'), h('div', 'st-two', rows), st.hint('Chrome is the browser here, so the Firefox theme is not offered.')]);
  }

  window.IslaParts.stAppearance = appearanceGroup;
  // Island settings' Appearance is the same choice.
  window.IslaParts.stLook = (c) => c.state('look', defaults(c.s));
  window.IslaParts.stSetMode = (c, v) => setMode(c, c.state('look', defaults(c.s)), v);
  window.IslaParts.stPages.appearance = (c) => st.page([appearanceGroup(c), recolorGroup(c)]);
})();
