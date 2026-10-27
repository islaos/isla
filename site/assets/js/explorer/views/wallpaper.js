// Explorer demos: the Wallpaper and theme page: images, and the four shaders as moving color fields with their pauses.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const X = window.IslaExplorer;

  const IMAGES = ['', 'dunes'];
  const SHADERS = ['drift', 'aurora', 'mesh', 'tide'];
  // WallpaperActivity's reasons, in order, with words.js's lines.
  const PAUSED = [
    ['reduced', 'Paused: Reduced motion is on', 'Island settings, Reduced motion'],
    ['held', 'Paused', 'Play to start it again'],
    ['max', 'Paused: a maximized window', 'Plays again when it is restored'],
  ];

  function tile(P, name, shader) {
    const b = h('button', 'xd-t', h('span', 'ex-wall'));
    b.type = 'button';
    if (name) b.dataset.wall = name;
    if (shader) b.dataset.shader = 1;
    b.setAttribute('aria-label', name ? name[0].toUpperCase() + name.slice(1) : 'Night sky');
    b.setAttribute('aria-pressed', String(P.wall === name));
    b.addEventListener('click', () => pick(P, name));
    return b;
  }

  // PlaybackGroup's first row: why it is paused, or its rate.
  function playback(P, shader, why) {
    const title = !shader ? 'A still wallpaper' : why ? why[1] : 'Playing';
    const sub = !shader ? 'Pick a shader to set it' : why ? why[2] : '30 fps on DP-2';
    const btn = h('button', 'g-pillbtn', [glyph(P.held ? 'play' : 'pause'), P.held ? 'Play' : 'Pause']);
    btn.disabled = !shader;
    btn.addEventListener('click', () => set(P, { held: !P.held }));
    return h('div', 'xd-play', [glyph(!shader ? 'f_image' : why ? 'pause' : 'play'), h('span', 'i-cc-heading', [h('b', null, title), h('span', 'i-dim', sub)]), btn]);
  }

  function paint(P) {
    const shaders = P.src === 'shaders';
    const shader = SHADERS.includes(P.wall);
    const why = shader && PAUSED.find((r) => P[r[0]]);
    P.tabs.forEach((b, i) => b.setAttribute('aria-selected', String(i === (shaders ? 1 : 0))));
    P.body.replaceChildren(
      h('small', 'i-dim', shaders ? '4 shaders, drawn on the GPU' : '~/Pictures/wallpapers, 2 images'),
      h('div', 'xd-grid', (shaders ? SHADERS : IMAGES).map((n) => tile(P, n, shaders))),
      ...(shaders ? [playback(P, shader, why)] : [])
    );
    P.ctx.set('wall', P.wall);
    P.ctx.set('shader', shader);
    P.ctx.set('still', !!why);
    P.win.classList.toggle('xd-max', P.max);
    if (P.live) X.caption.controls([{ label: P.max ? 'Restore Ghostty' : 'Maximize Ghostty', run: () => set(P, { max: !P.max }) }]);
  }
  const set = (P, change) => {
    Object.assign(P, change);
    paint(P);
  };
  function pick(P, name) {
    set(P, { wall: name });
    const shader = SHADERS.includes(name);
    P.ctx.say(shader ? `**${name[0].toUpperCase() + name.slice(1)}**: a moving wallpaper Isla draws itself, nothing downloaded.` : 'A still wallpaper: one picture, nothing redrawn.');
  }

  function page(ctx, src, live) {
    const tabs = ['Images', 'Shaders'].map((name, i) => {
      const b = h('button', 'g-tab', name);
      b.type = 'button';
      b.setAttribute('role', 'tab');
      b.addEventListener('click', () => set(P, { src: i ? 'shaders' : 'images' }));
      return b;
    });
    const body = h('div');
    body.style.display = 'contents';
    const P = { ctx, src, live, tabs, body, wall: src === 'shaders' ? 'aurora' : '', held: false, max: false, reduced: ctx.reduced(), win: ctx.windows()[0] };
    const head = h('div', 'i-cc-head', [h('span', 'i-cc-badge', glyph('f_image')), h('span', 'i-cc-heading', [h('b', null, 'Wallpaper and theme'), h('span', 'i-dim', 'Super+Shift+W')])]);
    ctx.layer('', true).append(h('div', 'xd-card', [head, h('span', 'g-tabs', tabs), body]));
    ctx.set('peek', true);
    ctx.onEnd(() => P.win.classList.remove('xd-max'));
    paint(P);
    return P;
  }

  const get = (ctx, live) => ctx.wp || (ctx.wp = page(ctx, ctx.feature.id === 'shaders' ? 'shaders' : 'images', live));
  const step = (change, hold) => (ctx) => {
    set(get(ctx), change);
    return hold;
  };
  const TRY = {
    wallpaper: 'Pick an image, or switch to **Shaders** for moving ones. Maximize Ghostty to see a shader pause.',
    shaders: 'Pick one of the four shaders. **Pause** holds it; a maximized window or reduced motion pauses it too.',
  };
  const WATCH = {
    wallpaper: [step({}, 1000), step({ wall: 'dunes' }, 1400), step({ src: 'shaders' }, 1000), step({ wall: 'aurora' }, 2000)],
    shaders: [step({}, 1800), step({ wall: 'tide' }, 1800), step({ max: true }, 2200)],
  };
  Object.keys(TRY).forEach((id) =>
    X.view(
      id,
      (ctx) => {
        get(ctx, true);
        ctx.say(TRY[id]);
      },
      { watch: WATCH[id] }
    )
  );
})();
