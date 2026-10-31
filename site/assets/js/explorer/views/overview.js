// The workspace overview (Super+grave) on the desk's windows: every workspace of the monitor; drag a window onto another to move it, click to go.
(function () {
  'use strict';

  const { h, appIcon } = window.Isla;
  const X = window.IslaExplorer;

  // One box per workspace, its windows as tiles; the shown one wears the
  // accent ring, the keyboard's one a focus ring.
  function render(O) {
    O.cells = {};
    O.grid.replaceChildren(
      ...X.win.workspaces.map((n) => {
        const wins = X.win.list.filter((w) => w.open && w.ws === n);
        const cls = 'xd-box' + (n === X.state.ws ? ' is-shown' : '') + (n === O.key ? ' is-key' : '');
        const box = h('div', cls, wins.map((w) => tile(O, w)));
        box.addEventListener('click', (e) => e.target === box && go(O, n));
        O.cells[n] = box;
        return h('div', null, [box, h('small', 'i-dim', 'Workspace ' + n + (wins.length ? '' : ', empty'))]);
      })
    );
  }
  function tile(O, w) {
    const t = h('div', 'xd-win', appIcon(w.icon, 24));
    t.title = w.app;
    t.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      O.drag = { w, p0: O.ctx.point(e), moved: false };
      O.ghost = O.layer.appendChild(h('div', 'xd-win xd-ghost', appIcon(w.icon, 24)));
      move(O, O.ctx.point(e));
    });
    return t;
  }

  const inside = (r, p) => p.x >= r.x && p.x <= r.x + r.w && p.y >= r.y && p.y <= r.y + r.h;
  function move(O, p) {
    const d = O.drag;
    if (!d) return;
    d.moved = d.moved || Math.abs(p.x - d.p0.x) + Math.abs(p.y - d.p0.y) > 6;
    d.n = +Object.keys(O.cells).find((n) => inside(O.ctx.rect(O.cells[n]), p)) || 0;
    O.ghost.hidden = !d.moved;
    Object.assign(O.ghost.style, { left: p.x - 32 + 'px', top: p.y - 20 + 'px' });
    for (const n in O.cells) O.cells[n].classList.toggle('is-over', d.moved && +n === d.n && d.n !== d.w.ws);
  }
  // A drag moves the window there; a click focuses it and closes.
  function drop(O) {
    const d = O.drag;
    if (!d) return;
    O.drag = null;
    O.moved = d.moved;
    O.ghost.remove();
    if (!d.moved) {
      X.rest();
      X.win.focus(d.w.id, true);
      return X.say(`Focused **${d.w.app}** on workspace ${d.w.ws}, and the overview closed.`);
    }
    if (d.n && d.n !== d.w.ws) {
      X.win.move(d.w.id, d.n);
      X.say(`Moved **${d.w.app}** to workspace ${d.n}.`);
    }
    render(O);
  }
  function go(O, n) {
    X.rest();
    X.win.go(n, true);
    X.say(`Went to workspace ${n}, and the overview closed.`);
  }

  // OverviewKeys.qml: arrows walk the workspaces, Enter goes there.
  function onKey(O, e) {
    if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) return;
    const list = X.win.workspaces;
    const i = list.indexOf(O.key);
    const to = { ArrowLeft: list[i - 1], ArrowRight: list[i + 1] }[e.key];
    if (e.key === 'Enter') go(O, O.key);
    else if (to) {
      O.key = to;
      render(O);
    } else return;
    e.preventDefault();
  }

  X.view('overview', (ctx) => {
    const layer = ctx.layer('ex-dim', true);
    const O = { ctx, layer, grid: h('div', 'xd-grid'), key: X.state.ws };
    const keys = ['Arrows', 'move', 'Enter', 'go', 'Esc', 'close'].map((k, i) => (i % 2 ? k : h('kbd', null, k)));
    const head = h('div', 'i-cc-head', [
      h('span', 'i-cc-badge', window.Isla.glyph('grid')),
      h('span', 'i-cc-heading', [h('b', null, 'Workspaces'), h('span', 'i-dim', 'DP-2. Drag a window onto a workspace to move it.')]),
      h('span', 'xd-keys', keys),
    ]);
    layer.append(h('div', 'ex-card xd-ovc', [head, O.grid]));
    ctx.on(document, 'keydown', (e) => onKey(O, e));
    ctx.on(layer, 'pointermove', (e) => move(O, ctx.point(e)));
    ctx.on(layer, 'pointerup', () => drop(O));
    ctx.on(layer, 'click', (e) => {
      if (e.target === layer && !O.moved) X.rest();
      O.moved = false;
    });
    render(O);
    ctx.say('Drag a window onto another workspace to move it. A click on a window or a workspace goes there; Esc closes.');
  });
})();
