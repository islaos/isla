// Explorer previews: the island's glances, Agents, bubbles, quick actions and edit mode.
(function () {
  'use strict';

  const X = window.IslaExplorer;
  const { h, glyph, Glances } = window.Isla;
  const { SAMPLE } = window.IslaSite;

  const D = Object.assign({}, SAMPLE, { time: '13:42', at: 62, upNext: 'Paper Lanterns', track: SAMPLE.song.track });
  const timer = (more) => Object.assign({}, D, { timer: Object.assign({ running: true }, SAMPLE.timer, more) });
  const RUN = timer();

  const step = (line, fn, hold) => (ctx) => {
    ctx.say(line);
    if (fn) fn(ctx);
    return hold;
  };
  function show(ctx, name, data) {
    const view = ctx.island.define('x-' + ctx.feature.id + '-' + name, Object.assign({}, D, data));
    ctx.island.show(view.name);
    return view;
  }
  function row(ctx, name, parts) {
    const view = show(ctx, name, { view: 'glance_weather' });
    view.line.className = 'g-row rv';
    view.line.replaceChildren(...parts);
    ctx.island.refit(view.name);
  }

  function menu(ctx, kind, d, hit, more, host) {
    drop(ctx);
    const g = Glances[kind];
    const o = g.head ? g.head(d) : { icon: g.icon, text: g.label };
    const rows = g.actions(d).concat(more || []).map((a, i) =>
      h('span', 'dk-qa-row' + (a.on ? ' is-on' : '') + (i === hit ? ' is-hit' : ''), [glyph(a.icon), h('span', null, a.label), a.hint ? h('span', 'dk-qa-hint', a.hint) : null])
    );
    const head = h('div', 'dk-qa-head', [glyph(o.icon), o.text, o.bold ? h('b', null, o.bold) : null, o.tail || null]);
    const el = h('div', 'dk-qa is-shown' + (host ? ' is-bubble' : ''), [h('span', 'dk-qa-neck'), h('div', 'dk-qa-card', [head, ...rows])]);
    (host || ctx.island.root).append(el);
    ctx.m = el;
    ctx.onEnd(() => el.remove());
  }
  const drop = (ctx) => ctx.m && ctx.m.remove();
  const POP = [{ icon: 'pin', label: 'Pop out as bubble', hint: 'drag \u2193' }];

  function glance(kind, lines, d) {
    const g = Glances[kind];
    return [
      step(lines[0], (ctx) => show(ctx, 'row', Object.assign({ view: g.row }, d))),
      step(lines[1], (ctx) => show(ctx, 'card', Object.assign({ view: g.card }, d)), 2200),
      step(lines[2], (ctx) => {
        show(ctx, 'row', Object.assign({ view: g.row }, d));
        menu(ctx, kind, Object.assign({}, D, d), -1, POP);
      }, 2200),
    ];
  }

  X.script('weather', glance('weather', ['The **Weather** glance: now, and the rain.', 'Click it for the next hours.', 'Right click for its quick actions.']));
  X.script('media', glance('media', ['The **Media** glance: what plays now.', 'Click it: the player, and what is next.', 'Right click for its quick actions.']));
  X.script('timer', [
    ...glance('timer', ['The **Timer** glance, its ring emptying.', 'Click it: timer, stopwatch, alarms.', 'Right click for its quick actions.'], RUN),
    step('At zero it rings.', (ctx) => {
      const done = timer({ left: 0, done: true, running: false });
      show(ctx, 'row', Object.assign({ view: 'glance_timer' }, done));
      menu(ctx, 'timer', done, 0);
    }, 2000),
  ]);

  X.script('lyrics', [
    step('The **Lyrics** glance: the line playing now.', (ctx) => show(ctx, 'row', { view: 'glance_lyrics' })),
    step('Line by line, in time with the song.', (ctx) => show(ctx, 'row', { view: 'glance_lyrics', at: 66 })),
    step('Click it for the lines around it.', (ctx) => show(ctx, 'card', { view: 'card_lyrics', at: 66 }), 2400),
  ]);

  X.script('dnd', [
    step("**Do not disturb**, in Home's quick actions.", (ctx) => menu(ctx, 'home', D, -1), 2000),
    step('On: banners wait in the history, critical ones aside.', (ctx) => menu(ctx, 'home', Object.assign({}, D, { dnd: true }), 1), 2600),
    step('Pinned open, the pill shows a bell.', (ctx) => {
      drop(ctx);
      const view = show(ctx, 'pill', { view: 'compact' });
      view.el.querySelector('.i-c-status').prepend(glyph('bell_off'));
      delete view.widths;
      ctx.island.refit(view.name);
    }, 2200),
  ]);

  X.script('quick-actions', [
    step('Right click a glance, or **Shift+F10**, for its menu.', (ctx) => show(ctx, 'row', { view: 'glance_calendar' })),
    step("The Calendar's quick actions.", (ctx) => menu(ctx, 'calendar', D, -1, POP), 2400),
    step('Pick a row: **Copy Meet link**.', (ctx) => menu(ctx, 'calendar', D, 1, POP), 2000),
  ]);

  function bubble(ctx) {
    const mini = h('div', 'dk-bub-mini', Glances.timer.mini(RUN));
    const body = h('div', 'dk-bub-body is-r', mini);
    const el = h('div', 'dk-bub', [h('span', 'isla-shoulder isla-shoulder-l dk-small'), body, h('span', 'isla-shoulder isla-shoulder-r')]);
    const layer = h('div', 'dk-blayer', el);
    ctx.island.host.append(layer);
    ctx.onEnd(() => layer.remove());
    body.style.width = mini.offsetWidth + 'px';
    el.style.transform = `translateX(${ctx.island.views.compact.width / 2 + 8}px)`;
    ctx.b = el;
  }

  X.script('bubbles', [
    step('Pop a glance out: **Super+Alt+B**, or its quick actions.', (ctx) => {
      show(ctx, 'row', Object.assign({ view: 'glance_timer' }, RUN));
      menu(ctx, 'timer', RUN, 3, POP);
    }, 2200),
    step('Timer popped out as a bubble on the right.', (ctx) => {
      drop(ctx);
      ctx.island.show('compact');
      bubble(ctx);
    }, 2400),
    step('Its quick actions add **Return to island**.', (ctx) => menu(ctx, 'timer', RUN, 3, [{ icon: 'up', label: 'Return to island', hint: 'Delete' }], ctx.b), 2400),
  ]);

  const chips = (order, hidden) => ({ view: 'deck_edit', items: order.split(' ').map((kind) => ({ kind, hidden: kind === hidden })) });
  X.script('edit', [
    step("**Edit glances**, in Home's quick actions.", (ctx) => menu(ctx, 'home', D, 0)),
    step('The pill turns into chips: drag to reorder.', (ctx) => {
      drop(ctx);
      show(ctx, 'chips', chips('home calendar timer media weather'));
    }, 2000),
    step('Weather moved up; the eye keeps Media on Home only.', (ctx) => show(ctx, 'chips', chips('home weather calendar timer media', 'media')), 2200),
    step('**Done** applies it.', (ctx) => ctx.island.show('compact'), 1400),
  ]);

  const robot = (cls) => h('span', 'ig' + cls, window.IslaFeatures.glyphs.robot);
  const ask = { summary: 'Claude Code wants to run a command', body: 'npm test -- upload', icon: 'console', actions: ['Deny', 'Always allow', 'Allow once'] };
  X.script('agents', [
    step("The **Agents** glance: Paseo's agents, waiting ones first.", (ctx) => row(ctx, 'row', [robot(' x-coral'), h('b', 'x-coral', '1 waiting'), h('span', 'i-dim', '2 running')]), 2000),
    step('A prompt opens on the pill: answer it there, or in Paseo.', (ctx) => show(ctx, 'ask', { view: 'notification', notification: ask }), 2800),
    step('The receipt; the agent goes on.', (ctx) => row(ctx, 'done', [glyph('check_circle', 'i-mok'), h('b', null, 'Allowed')]), 1400),
    step('Three running, none waiting.', (ctx) => row(ctx, 'row', [robot(''), h('b', null, '3 running')]), 1800),
  ]);
})();
