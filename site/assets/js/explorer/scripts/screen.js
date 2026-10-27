// Explorer previews: screenshots, recordings, Annotate, Pick a color, Text from a region.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { h, glyph } = window.Isla;
  const NS = 'http://www.w3.org/2000/svg';
  const HEX = '#1E65AA';

  const step = (line, fn, hold) => (ctx) => {
    ctx.say(line);
    if (fn) fn(ctx);
    return hold;
  };
  function show(ctx, name, data) {
    const view = ctx.island.define('x-' + ctx.feature.id + '-' + name, data);
    ctx.island.show(view.name);
    return view;
  }
  function screen(ctx, cls, r) {
    if (ctx.f) ctx.f.remove();
    ctx.f = ctx.layer(cls + ' is-passive');
    const box = r && ctx.f.appendChild(h('div', 'ex-region'));
    if (r) box.style.cssText = `left:${r.x}px;top:${r.y}px;width:${r.w}px;height:${r.h}px`;
  }
  const focused = (ctx) => ctx.windows()[ctx.phone ? 0 : 1];
  const note = (summary, actions, more) => ({ view: 'notification', notification: Object.assign({ summary, actions, when: 'now' }, more) });

  function shotNote(ctx, r, summary, extra) {
    r = r || { x: 0, y: 0, w: ctx.W, h: ctx.H };
    const k = Math.max(48 / r.w, 48 / r.h);
    const picture = h('span', 'thumb', [ctx.desk.querySelector('.ex-wall'), ...ctx.windows(), ...(extra || [])].map((n) => n.cloneNode(true)));
    picture.style.cssText = `width:${ctx.W}px;height:${ctx.H}px;transform:translate(${(48 - r.w * k) / 2 - r.x * k}px,${(48 - r.h * k) / 2 - r.y * k}px) scale(${k})`;
    show(ctx, 'note', note(summary, ['Open', 'Edit', 'Folder'], { body: 'Copied, and saved to Pictures/Screenshots', picture }));
  }

  const shot = (combo, what, rect) => [
    step(`**${combo}** takes ${what} at once, nothing to drag.`),
    step('Copied and saved: **Open** it, **Edit** it, or its **Folder**.', (ctx) => shotNote(ctx, rect(ctx), 'Screenshot captured'), 3400),
    step('Saved in Pictures/Screenshots, named by the time.', (ctx) => ctx.island.show('compact'), 1800),
  ];
  X.script('shot-monitor', shot('Shift+Print', 'the whole monitor', () => null));
  X.script('shot-window', shot('Alt+Print', 'the focused window', (ctx) => ctx.rect(focused(ctx))));

  const record = (where) => [
    step('The pill keeps the time; **Stop**, or the same key, ends it.', (ctx) => {
      if (ctx.f) ctx.f.remove();
      const view = show(ctx, 'rec', { view: 'recording', where });
      let s = 2;
      view.setTime(s);
      ctx.t = ctx.every(() => view.setTime(++s), 1000);
    }, 2600),
    step('Saved in Videos/Isla.', (ctx) => {
      ctx.cancel(ctx.t);
      show(ctx, 'saved', note('Recording saved', ['Open', 'Show in Files', 'Copy path'], { icon: 'record_circle' }));
    }, 2400),
  ];
  X.script('record-region', [
    step('**Super+Shift+R** records a region: drag one, or click a window.', null, 1400),
    step('Here, a drag.', (ctx) => screen(ctx, '', { x: 80, y: 150, w: 480, h: 270 }), 1400),
    ...record('Region on DP-2, with system audio'),
  ]);
  X.script('record-monitor', [step('**Super+Alt+R** records the focused monitor.'), ...record('DP-2, with system audio')]);

  const TOOLS = 'pen x-hl up x-box format_text pixelate x-er | #fb9769 #49a2fe #5ccf8f #fff | snowflake crop undo';
  function toolbar(ctx) {
    const parts = TOOLS.split(' ').map((g, i) => {
      const dot = g[0] === '#';
      const el = g === '|' ? h('span', 'x-div') : h('span', (dot ? 'x-dot' : 'x-tb') + ([0, 8, 13].includes(i) ? ' is-on' : i === 15 ? ' x-off' : ''), dot ? null : g[1] === '-' ? h('i', g) : glyph(g));
      if (dot) el.style.background = g;
      return el;
    });
    ctx.copy = h('span', 'x-tb x-wide', [glyph('copy'), 'Copy']);
    ctx.bar = ctx.layer('is-passive', true);
    ctx.bar.append(h('div', 'x-ann', [...parts, ctx.copy, h('span', 'i-mbtn is-sm is-accent', 'Done')]));
  }
  function stroke(ctx) {
    const w = ctx.rect(focused(ctx));
    const x = w.x + 60, y = w.y + 22;
    const svg = document.createElementNS(NS, 'svg');
    const path = svg.appendChild(document.createElementNS(NS, 'path'));
    svg.setAttribute('class', 'x-ink');
    svg.setAttribute('viewBox', `0 0 ${ctx.W} ${ctx.H}`);
    path.setAttribute('pathLength', '1');
    path.setAttribute('d', `M${x - 70} ${y + 4}C${x - 70} ${y - 34} ${x + 80} ${y - 30} ${x + 80} ${y}S${x - 40} ${y + 36} ${x - 78} ${y - 12}`);
    ctx.f.append(svg);
    if (!ctx.reduced()) void svg.getBoundingClientRect();
    svg.classList.add('is-on');
    ctx.ink = svg;
  }

  X.script('annotate', [
    step('**Super+Shift+D** freezes the screen; the pill becomes the bar of pens, shapes and text.', (ctx) => {
      screen(ctx, 'ex-frozen');
      toolbar(ctx);
    }, 2200),
    step('Draw on the screen: the pen, in Coral.', stroke),
    step('**Copy**; the screen stays frozen to draw more.', (ctx) => ctx.copy.replaceChildren(glyph('check'), 'Copied')),
    step('**Done** saves it, copied too.', (ctx) => {
      ctx.f.remove();
      ctx.bar.remove();
      shotNote(ctx, null, 'Annotated screenshot', [ctx.ink]);
    }, 2400),
  ]);

  X.script('color', [
    step('**Super+Shift+C** freezes the screens under a zoom lens: click a color.', (ctx) => {
      screen(ctx, '');
      const lens = ctx.f.appendChild(h('span', 'x-lens'));
      lens.style.cssText = `left:${ctx.W * 0.12}px;top:44px;background:${HEX}`;
    }, 2000),
    step('Its hex is on the clipboard.', (ctx) => {
      ctx.f.remove();
      show(ctx, 'pick', { view: 'picked', hex: HEX });
    }),
    step('Click it: rgb and hsl, a copy away.', (ctx) => {
      const row = (label) => h('span', 'dk-qa-row', [glyph('copy'), 'Copy ' + label]);
      const card = h('div', 'dk-qa-card', [h('div', 'dk-qa-head', [glyph('eyedropper'), h('b', null, HEX)]), row('rgb(30, 101, 170)'), row('hsl(210, 70%, 39%)')]);
      const menu = ctx.island.root.appendChild(h('div', 'dk-qa is-shown', [h('span', 'dk-qa-neck'), card]));
      ctx.onEnd(() => menu.remove());
    }, 2600),
  ]);

  X.script('text', [
    step('**Super+Shift+X** freezes the screen: drag over any text, or click a window.', (ctx) => screen(ctx, 'ex-frozen')),
    step('Tesseract reads it, in Portuguese and English.', (ctx) => {
      const w = ctx.rect(ctx.windows()[0]);
      screen(ctx, 'ex-frozen', { x: w.x + 8, y: w.y + 40, w: Math.min(420, w.w - 16), h: 92 });
    }, 1800),
    step('The text is on the clipboard, out of its history.', (ctx) => {
      ctx.f.remove();
      const view = show(ctx, 'note', { view: 'picked', hex: '' });
      view.el.firstChild.replaceChildren(glyph('text_recognition', 'i-accent'), h('b', null, '4 lines copied'), h('span', 'i-dim', 'por, eng'));
      ctx.island.refit(view.name);
    }, 2800),
  ]);
})();
