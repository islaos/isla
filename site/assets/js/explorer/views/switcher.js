// The window switcher (Alt+Tab) on the desk's windows: by recency, grouped by workspace, the next one picked; release Alt (or Enter, or a click) to switch.
(function () {
  'use strict';

  const { h, appIcon } = window.Isla;
  const X = window.IslaExplorer;

  function build(S) {
    const title = h('b');
    const where = h('small');
    const groups = {};
    const strip = h('div', 'x-sw-strip');
    S.cards = S.wins.map((w, i) => {
      if (!groups[w.ws]) strip.append(h('div', null, [h('small', null, 'Workspace ' + w.ws), (groups[w.ws] = h('div', 'x-sw-strip'))]));
      const card = h('button', 'x-sw-card', [h('span', null, appIcon(w.icon, 48)), h('p', null, [appIcon(w.icon, 20), w.app])]);
      card.type = 'button';
      card.addEventListener('click', () => commit(S, i));
      card.addEventListener('pointerenter', () => pick(S, i));
      return groups[w.ws].appendChild(card);
    });
    const keys = X.keys.standIn('switcher');
    const head = h('div', 'x-sw-head', [h('span', null, [title, where]), h('kbd', null, keys.next), 'next', h('kbd', null, keys.prev), 'back', h('kbd', null, 'Esc'), 'cancel. ' + keys.commit]);
    S.layer.append(h('div', 'x-sw', [head, strip]));
    S.title = title;
    S.where = where;
  }
  function pick(S, i) {
    S.i = (i + S.wins.length) % S.wins.length;
    S.cards.forEach((c, j) => c.classList.toggle('is-on', S.i === j));
    S.title.textContent = S.wins[S.i].app;
    S.where.textContent = 'Workspace ' + S.wins[S.i].ws;
  }
  function commit(S, i) {
    const w = S.wins[i === undefined ? S.i : i];
    X.rest();
    X.win.focus(w.id, true);
    X.say(`Switched to **${w.app}**, on workspace ${w.ws}.`);
  }

  X.view('switcher', (ctx) => {
    const wins = X.win.recent();
    if (wins.length < 2) {
      return void ctx.say('Open a second window first (tap **Super** for the launcher): the switcher needs two.');
    }
    const S = { ctx, wins, layer: ctx.layer('ex-dim', true), i: 0 };
    build(S);
    pick(S, ctx.detail.back ? -1 : 1);
    ctx.on(document, 'keydown', (e) => {
      const step = { ArrowRight: 1, ArrowLeft: -1, Tab: e.shiftKey ? -1 : 1 }[e.key];
      if (step) {
        e.preventDefault();
        pick(S, S.i + step);
      } else if (e.key === 'Enter') {
        e.preventDefault();
        commit(S);
      }
    });
    ctx.on(S.layer, 'click', (e) => e.target === S.layer && X.rest());
    ctx.say('Windows by recency, grouped by workspace, the next one picked. Click one, or let go of the keys to switch.');
    return { next: (back) => pick(S, S.i + (back ? -1 : 1)), commit: () => commit(S) };
  });
})();
