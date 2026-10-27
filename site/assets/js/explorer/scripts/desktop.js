// Explorer previews: the window switcher and Appearance.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { h, appIcon } = window.Isla;

  const step = (line, fn, hold) => (ctx) => {
    ctx.say(line);
    fn(ctx);
    return hold;
  };

  const WINDOWS = [
    ['ghostty', '~/isla: nix build', 1],
    ['chrome', 'Release notes - Google Chrome', 1],
    ['slack', '#release - Slack', 2],
    ['spotify', 'Harbour Lights', 3],
  ];

  function switcher(ctx) {
    const title = h('b');
    const where = h('small');
    const groups = {};
    const strip = h('div', 'x-sw-strip');
    const cards = WINDOWS.map(([app, name, ws]) => {
      if (!groups[ws]) strip.append(h('div', null, [h('small', null, 'Workspace ' + ws), (groups[ws] = h('div', 'x-sw-strip'))]));
      return groups[ws].appendChild(h('div', 'x-sw-card', [h('span', null, appIcon(app, 48)), h('p', null, [appIcon(app, 20), name])]));
    });
    const head = h('div', 'x-sw-head', [h('span', null, [title, where]), h('kbd', null, 'Tab'), 'next', h('kbd', null, 'Shift+Tab'), 'back', h('kbd', null, 'Esc'), 'cancel. Release Alt to switch.']);
    ctx.sw = ctx.layer('is-passive', true);
    ctx.sw.append(h('div', 'x-sw', [head, strip]));
    ctx.pick = (i) => {
      cards.forEach((c, j) => c.classList.toggle('is-on', i === j));
      title.textContent = WINDOWS[i][1];
      where.textContent = 'Workspace ' + WINDOWS[i][2];
    };
  }

  X.script('switcher', [
    step('**Alt+Tab**: windows by recency, by workspace, the next one picked.', (ctx) => {
      switcher(ctx);
      ctx.pick(1);
    }, 2600),
    step('**Tab** steps on, **Shift+Tab** back, **Esc** cancels.', (ctx) => ctx.pick(2), 2000),
    step('Release **Alt**: Slack comes to the front.', (ctx) => ctx.sw.remove(), 1800),
  ]);

  const SWATCHES = {
    Wallpaper: '#8fcdff #b6c9dc #1d2a36 #0f1418 #d3bde6',
    Dark: '#49a2fe #92ccff #242424 #1e1e1e #fb9769',
    Light: '#1d6fd1 #3a6a99 #ebe5db #f3eee6 #b8541f',
  };
  const seg = (...opts) => h('span', 'x-seg', opts.map((o) => h('span', null, o)));
  const row = (title, sub, ctl, more) => h('div', 'x-row', [h('span', null, [h('b', null, title), sub, more]), ctl]);

  function appearance(ctx) {
    const a = { mode: seg('Automatic', 'Light', 'Dark'), from: seg('Wallpaper', 'Built-in', 'Custom'), sub: h('small'), sw: h('div', 'x-sw5') };
    a.palette = row('Palette', h('small', null, "Isla's own palettes"), seg('Laguna', 'ADW'));
    const main = h('div', 'x-main', [
      h('h3', null, 'Appearance'),
      row('Appearance', h('small', null, 'Super+Shift+T switches; GTK and apps follow'), a.mode),
      row('Colors from', a.sub, a.from, a.sw),
      a.palette,
    ]);
    ctx.layer('is-passive', true).append(h('div', 'x-app', main));
    ctx.a = a;
  }
  function colors(ctx, from, mode) {
    const a = ctx.a;
    for (const s of [a.from, a.mode, a.palette.lastChild]) for (const c of s.children) c.className = [from, mode, 'Laguna'].includes(c.textContent) ? 'is-on' : '';
    a.sub.textContent = from === 'Built-in' ? 'Isla, Laguna' : 'Generated from the wallpaper with matugen';
    a.palette.hidden = from !== 'Built-in';
    const list = SWATCHES[a.palette.hidden ? from : mode].split(' ');
    a.sw.replaceChildren(...list.map(() => h('i')));
    list.forEach((c, i) => (a.sw.children[i].style.background = c));
  }

  X.script('appearance', [
    step('Settings > **Appearance**: colors generated from the wallpaper with matugen.', (ctx) => {
      appearance(ctx);
      colors(ctx, 'Wallpaper', 'Dark');
    }, 2400),
    step("Or Isla's own palettes: Laguna, the brand's, or GNOME's ADW.", (ctx) => colors(ctx, 'Built-in', 'Dark'), 2200),
    step('Light, Dark or Automatic; **Super+Shift+T** flips light and dark.', (ctx) => {
      ctx.set('mode', 'light');
      colors(ctx, 'Built-in', 'Light');
    }, 2400),
  ]);
})();
