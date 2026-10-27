// Explorer demos: the Control center (Night light and Dark mode change the desk) and Dark mode's flip.
(function () {
  'use strict';

  const { h } = window.Isla;
  const X = window.IslaExplorer;

  // The two tiles that change the desk, said when they flip.
  const LINES = {
    night: ['Night light warms the screen over two seconds.', 'Night light is off.'],
    dark: ['Dark mode: the island on pure black.', 'Light: everything light, the pill included. GTK and apps follow.'],
  };

  function apply(ctx, id, on) {
    if (id === 'night') ctx.set('warm', on);
    if (id === 'dark') ctx.set('mode', on ? null : 'light');
  }
  function open(ctx) {
    let tile = null;
    const view = ctx.island.define('x-control', {
      view: 'control',
      onToggle(id, on) {
        apply(ctx, id, on);
        ctx.say(LINES[id] ? LINES[id][on ? 0 : 1] : `**${tile.children[1].textContent}**: ${tile.lastChild.textContent}.`);
      },
      onSlide: (kind, v) => ctx.say(kind === 'volume' ? `Volume ${v}% on Studio speakers.` : `Brightness ${v}% on both monitors, over DDC/CI.`),
    });
    ctx.on(view.el, 'click', (e) => (tile = e.target.closest('.i-cc-main')), true);
    ctx.island.show('x-control');
    return view;
  }
  const flip = (id, on, hold) => (ctx) => {
    const view = ctx.cc || (ctx.cc = open(ctx));
    if (id) {
      view.set(id, on);
      apply(ctx, id, on);
    }
    return hold;
  };

  X.view(
    'control',
    (ctx) => {
      open(ctx);
      ctx.say('Flip a tile or drag a slider. **Night light** warms the desk; **Dark mode** off turns everything light.');
    },
    { watch: [flip(null, 0, 1000), flip('night', true, 1600), flip('dark', false, 2200)] }
  );

  // Appearance's Light and Dark (Super+Shift+T), the desk with it.
  function appearance(ctx) {
    const tabs = ['Light', 'Dark'].map((name) => {
      const b = h('button', 'g-tab', name);
      b.type = 'button';
      b.setAttribute('role', 'tab');
      b.addEventListener('click', () => set(name === 'Light'));
      return b;
    });
    const card = h('div', 'xd-card xd-dark', [
      h('b', null, 'Appearance'),
      h('span', 'g-tabs', tabs),
      h('small', 'i-dim', 'Super+Shift+T switches; GTK and apps follow'),
    ]);
    const set = (light) => {
      ctx.set('mode', light && 'light');
      tabs.forEach((b, i) => b.setAttribute('aria-selected', String(i === (light ? 0 : 1))));
    };
    ctx.layer('', false).append(card);
    set(false);
    return set;
  }
  const mode = (light, hold) => (ctx) => {
    (ctx.dk || (ctx.dk = appearance(ctx)))(light);
    return hold;
  };

  X.view(
    'dark',
    (ctx) => {
      appearance(ctx);
      ctx.say('Press **Light** or **Dark**: the island and the windows switch together, as GTK and apps do.');
    },
    { watch: [mode(false, 1000), mode(true, 2400)] }
  );
})();
