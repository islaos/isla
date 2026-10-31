// Settings, Wallpaper: the picker (Images or Shaders, the monitors it sets, the search, the grid and its buttons), Playback, then the Appearance group (shell/wallpaper/).
(function () {
  'use strict';

  const { h } = window.Isla;
  const P = window.IslaParts;
  const st = P.st;

  const defaults = (s) => () => ({ kind: 'shaders', target: '', query: '', held: false, fps: 30, speed: 1, behind: true, current: s.wallpaper || 'tide' });

  const shaders = () => (window.IslaWall ? window.IslaWall.list : []);

  // WallpaperTile.qml: the wallpaper at 16:9 with its name over its foot,
  // the accent ring on the one set. The poster is IslaWall's when it can
  // draw one, its four colors until then.
  function tile(c, p, w) {
    const face = h('span', 'st-tile-face');
    const cols = c.s.dark ? w.dark : w.light;
    face.style.background = `radial-gradient(120% 90% at 20% 15%, ${cols[2]}, transparent 60%), radial-gradient(100% 80% at 85% 90%, ${cols[3]}, transparent 55%), linear-gradient(160deg, ${cols[0]}, ${cols[1]})`;
    const W = window.IslaWall;
    if (W && W.poster) {
      W.poster(w.name, c.s.dark, 192, 108).then((url) => {
        if (url) face.style.background = `center / cover url("${url}")`;
      }, () => {});
    }
    const b = st.button('st-tile' + (p.current === w.name ? ' is-current' : ''), [face, h('b', null, w.title)], () => set(c, p, w.name), 'tile-' + w.name);
    b.setAttribute('aria-pressed', String(p.current === w.name));
    return b;
  }

  function set(c, p, name) {
    p.current = name;
    c.s.wallpaper = name;
    c.emit({ type: 'wallpaper', name });
    c.redraw();
  }

  function stepTo(c, p, how) {
    const all = shaders();
    if (!all.length) return;
    const i = Math.max(0, all.findIndex((w) => w.name === p.current));
    const j = how === 'random' ? (i + 1 + Math.floor(Math.random() * (all.length - 1))) % all.length : (i + how + all.length) % all.length;
    set(c, p, all[j].name);
  }

  function picker(c, p) {
    const source = st.seg('Wallpapers', [['images', 'Images'], ['shaders', 'Shaders']], p.kind, (v) => {
      p.kind = v;
      c.redraw();
    }, 'wall-kind');
    const targets = st.seg('Monitors', [['', 'Both monitors'], ['DP-2', 'DP-2'], ['HDMI-A-1', 'HDMI-A-1']], p.target, (v) => (p.target = v), 'wall-target');
    const items = [h('div', 'st-wall-top', [source, targets])];
    const browse = st.pill('Browse Wallhaven', { small: true, glyph: 'magnify', onClick: () => c.emit({ type: 'feature', id: 'wallhaven' }) });
    if (p.kind === 'images') {
      items.push(h('div', 'st-wall-label', '~/Pictures/wallpapers, 0 images'), st.hint('Put images in ~/Pictures/wallpapers, or find one on Wallhaven.'), h('div', 'st-buttons is-left', browse));
      return st.group(items);
    }
    const all = shaders();
    const label = h('span');
    const grid = h('div', 'st-grid');
    // A search only hides the tiles it leaves out, as the shell's does.
    const tiles = all.map((w) => [w, tile(c, p, w)]);
    const none = st.hint('');
    const filter = () => {
      const q = p.query.trim().toLowerCase();
      const shown = tiles.filter(([w, b]) => !(b.hidden = !!q && !(w.title + ' ' + w.name).toLowerCase().includes(q)));
      label.textContent = (q ? shown.length + ' of ' + all.length : all.length) + ' shaders, drawn on the GPU';
      none.textContent = 'No shader matches "' + p.query.trim() + '".';
      none.hidden = shown.length > 0;
    };
    grid.append(...tiles.map((t) => t[1]), none);
    const find = st.field({ glyph: 'magnify', label: 'Search by title or tag', placeholder: 'Search by title or tag', value: p.query, key: 'wall-find', onInput: (v) => {
      p.query = v;
      filter();
    } });
    filter();
    items.push(h('div', 'st-wall-label', [label, find.el]), grid);
    const nav = [['Previous', 'back', -1], ['Next', 'forward', 1], ['Random', 'shuffle', 'random']].map(([t, glyph, how]) => st.pill(t, { small: true, glyph, onClick: () => stepTo(c, p, how) }));
    items.push(h('div', 'st-buttons is-left', nav.concat(browse)));
    return st.group(items);
  }

  // PlaybackGroup.qml: whether it plays and why not, the frame rate, the
  // speed and Pause behind windows.
  function playback(c, p) {
    const rate = p.fps === 'display' ? 144 : p.fps;
    const sub = p.held ? 'Play to start it again' : rate + ' fps on DP-2, ' + Math.min(rate, 60) + ' fps on HDMI-A-1';
    const btn = st.pill(p.held ? 'Play' : 'Pause', { small: true, glyph: p.held ? 'play' : 'pause', key: 'wall-hold', onClick: () => {
      p.held = !p.held;
      c.redraw();
    } });
    return st.group([
      st.caption('Playback'),
      st.row({ glyph: p.held ? 'pause' : 'play', title: p.held ? 'Paused' : 'Playing', sub, end: [btn] }),
      st.row({ title: 'Frame rate', sub: 'The higher, the more power it uses', end: [st.seg('Frame rate', [[24, '24'], [30, '30'], [60, '60'], ['display', 'Display']], p.fps, (v) => {
        p.fps = v;
        c.redraw();
      }, 'wall-fps')] }),
      st.row({ title: 'Speed', sub: 'How fast the shaders move', end: [st.seg('Speed', [[1, '1x'], [2, '2x'], [4, '4x'], [8, '8x']], p.speed, (v) => (p.speed = v), 'wall-speed')] }),
      st.switchRow({ title: 'Pause behind windows', sub: 'Windows filling the monitor, maximized or fullscreen', on: p.behind, onChange: (on) => (p.behind = on) }),
    ]);
  }

  P.stPages.wallpaper = (c) => {
    // `s.wallpaper` is the wallpaper's name; the picker's own state is `wall`.
    const p = c.state('wall', defaults(c.s));
    if (c.s.wallpaper) p.current = c.s.wallpaper;
    return st.page([picker(c, p), p.kind === 'shaders' ? playback(c, p) : null, P.stAppearance(c)]);
  };
})();
