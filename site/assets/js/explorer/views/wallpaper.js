// The Wallpaper and theme page (Super+Shift+W) on the desk: images and IslaWall's shaders as tiles; a pick changes the desk's wallpaper; the Playback row says why it pauses.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const X = window.IslaExplorer;

  // A tile: the shader's poster (IslaWall.poster) or the drawn image.
  function tile(P, item, shader) {
    const face = h('span', 'ex-wall' + (shader ? ' xd-poster' : ''));
    const b = h('button', 'xd-t', [face, h('small', 'xd-t-name', item.title)]);
    b.type = 'button';
    if (!shader && item.name) b.dataset.wall = item.name;
    b.setAttribute('aria-label', item.title);
    b.setAttribute('aria-pressed', String(X.wall.name === item.name));
    b.addEventListener('click', () => pick(P, item, shader));
    const IW = window.IslaWall;
    if (shader && IW && IW.poster) {
      IW.poster(item.name, X.state.dark, 160, 96).then((url) => (face.style.backgroundImage = `url("${url}")`), () => {});
    } else if (shader && IW && IW.colors) {
      IW.colors(item.name, X.state.dark).forEach((c, i) => face.style.setProperty('--c' + i, c));
    }
    return b;
  }

  // PlaybackGroup's first row: why it is paused, or its rate; Pause or Play.
  function playback() {
    const shader = X.wall.isShader(X.wall.name);
    const why = X.wall.reason();
    const title = !shader ? 'A still wallpaper' : why ? why[2] : 'Playing';
    const sub = !shader ? 'Pick a shader to set it' : why ? why[3] : '30 fps on DP-2';
    const btn = h('button', 'g-pillbtn', [glyph(X.state.held ? 'play' : 'pause'), X.state.held ? 'Play' : 'Pause']);
    btn.type = 'button';
    btn.disabled = !shader;
    btn.addEventListener('click', () => X.set('held', !X.state.held));
    const focused = X.win.focused();
    const max = h('button', 'g-pillbtn', focused && focused.max ? 'Restore ' + focused.app : 'Maximize ' + (focused ? focused.app : 'a window'));
    max.type = 'button';
    max.disabled = !focused;
    max.addEventListener('click', () => focused && X.win.toggleMax(focused.id));
    return h('div', 'xd-play', [glyph(!shader ? 'f_image' : why ? 'pause' : 'play'), h('span', 'i-cc-heading', [h('b', null, title), h('span', 'i-dim', sub)]), btn, max]);
  }

  function paint(P) {
    const shaders = P.src === 'shaders';
    const list = shaders ? X.wall.shaders() : X.wall.images;
    P.tabs.forEach((b, i) => b.setAttribute('aria-selected', String(i === (shaders ? 1 : 0))));
    const note = shaders ? (list.length ? list.length + ' shaders, drawn on the GPU' : 'The shaders are still loading.') : '~/Pictures/wallpapers, 2 images';
    P.body.replaceChildren(h('small', 'i-dim', note), h('div', 'xd-grid' + (shaders ? ' xd-grid-sh' : ''), list.map((it) => tile(P, it, shaders))), playback());
  }
  function pick(P, item, shader) {
    X.wall.set(item.name);
    paint(P);
    X.say(shader ? `**${item.title}**: a moving wallpaper Isla draws itself, nothing downloaded. A maximized window or reduced motion pauses it.` : 'A still wallpaper: one picture, nothing redrawn.');
  }

  function page(ctx) {
    const tabs = ['Images', 'Shaders'].map((name, i) => {
      const b = h('button', 'g-tab', name);
      b.type = 'button';
      b.setAttribute('role', 'tab');
      b.addEventListener('click', () => {
        P.src = i ? 'shaders' : 'images';
        paint(P);
      });
      return b;
    });
    const body = h('div', 'xd-body');
    const P = { ctx, tabs, body, src: ctx.detail.src || (X.wall.isShader(X.wall.name) ? 'shaders' : 'images') };
    const head = h('div', 'i-cc-head', [h('span', 'i-cc-badge', glyph('f_image')), h('span', 'i-cc-heading', [h('b', null, 'Wallpaper and theme'), h('span', 'i-dim', 'Super+Shift+W')])]);
    ctx.layer('', true).append(h('div', 'xd-card', [head, h('span', 'g-tabs', tabs), body]));
    ctx.desk.toggleAttribute('data-peek', true);
    ctx.onEnd(() => ctx.desk.removeAttribute('data-peek'));
    const repaint = () => ctx.live && paint(P);
    ctx.onEnd(X.on('wall', repaint));
    ctx.onEnd(X.on('windows', repaint));
    paint(P);
  }

  X.view('wallpaper', (ctx) => {
    page(ctx);
    ctx.say('Pick an image, or **Shaders** for moving ones: the desk changes at once. Maximize a window to see a shader pause.');
  });
  X.view('shaders', (ctx) => {
    ctx.detail.src = 'shaders';
    page(ctx);
    ctx.say('Pick a shader. **Pause** holds it; a maximized window, Game mode or reduced motion pauses it too.');
  });

  // Appearance's Light and Dark (Super+Shift+T): the desk and the shaders follow.
  X.view('dark', (ctx) => {
    const tabs = ['Light', 'Dark'].map((name) => {
      const b = h('button', 'g-tab', name);
      b.type = 'button';
      b.setAttribute('role', 'tab');
      b.addEventListener('click', () => set(name === 'Dark'));
      return b;
    });
    const set = (dark) => {
      X.set('dark', dark);
      tabs.forEach((b, i) => b.setAttribute('aria-selected', String(i === (dark ? 1 : 0))));
    };
    ctx.layer('', true).append(h('div', 'xd-card xd-dark', [h('b', null, 'Appearance'), h('span', 'g-tabs', tabs), h('small', 'i-dim', 'Super+Shift+T switches; GTK and apps follow')]));
    set(X.state.dark);
    ctx.say('**Light** or **Dark**: the island, the windows and a shader wallpaper switch together, as GTK and apps do.');
  });
})();
