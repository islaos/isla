// Explorer demos: the workspace overview (Super+grave): two monitors' workspaces; drag a window onto one to move it.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const X = window.IslaExplorer;

  const MONITORS = [
    ['DP-1', [1, 2, 3], 1],
    ['HDMI-A-1', [4, 5], 4],
  ];
  const WINDOWS = () => [
    ['Ghostty', 'console', 1],
    ['Chrome', 'chrome', 1],
    ['Slack', 'slack', 2],
    ['Zathura', 'document', 3],
    ['Spotify', 'spotify', 4],
    ['Files', 'folder', 5],
  ];

  // A section per monitor; the shown workspace wears the accent ring.
  function render(O) {
    O.cells = {};
    O.grid.replaceChildren(
      ...MONITORS.flatMap(([name, list, shown]) => [
        h('small', 'i-dim', name),
        h(
          'div',
          'xd-grid',
          list.map((n) => {
            const cls = 'xd-box' + (n === shown ? ' is-shown' : '') + (n === O.key ? ' is-key' : '');
            const box = h('div', cls, O.wins.filter((w) => w[2] === n).map((w) => tile(O, w)));
            box.addEventListener('click', (e) => e.target === box && close(O, `Went to workspace ${n}, and the overview closed.`));
            O.cells[n] = box;
            return h('div', null, [box, h('small', 'i-dim', 'Workspace ' + n)]);
          })
        ),
      ])
    );
  }
  function tile(O, w) {
    const t = h('div', 'xd-win', glyph(w[1]));
    t.title = w[0];
    t.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      lift(O, w, O.ctx.point(e));
    });
    return t;
  }

  const inside = (r, p) => p.x >= r.x && p.x <= r.x + r.w && p.y >= r.y && p.y <= r.y + r.h;
  function lift(O, w, p) {
    O.drag = { w, p0: p, moved: false };
    O.ghost = O.layer.appendChild(h('div', 'xd-win xd-ghost', glyph(w[1])));
    move(O, p);
  }
  function move(O, p) {
    const d = O.drag;
    if (!d) return;
    d.moved = d.moved || Math.abs(p.x - d.p0.x) + Math.abs(p.y - d.p0.y) > 6;
    d.n = +Object.keys(O.cells).find((n) => inside(O.ctx.rect(O.cells[n]), p)) || 0;
    O.ghost.hidden = !d.moved;
    Object.assign(O.ghost.style, { left: p.x - 32 + 'px', top: p.y - 20 + 'px' });
    for (const n in O.cells) O.cells[n].classList.toggle('is-over', d.moved && +n === d.n && d.n !== d.w[2]);
  }
  // A drag moves the window there; a click goes to it and closes.
  function drop(O) {
    const d = O.drag;
    O.drag = null;
    O.moved = d.moved;
    O.ghost.remove();
    if (!d.moved) return close(O, `Focused **${d.w[0]}** on workspace ${d.w[2]}, and the overview closed.`);
    if (d.n && d.n !== d.w[2]) {
      O.ctx.say(`Moved **${d.w[0]}** to workspace ${d.n}.`);
      d.w[2] = d.n;
    }
    render(O);
  }
  // The overview closes and the play ends; the caption keeps what happened.
  function close(O, text) {
    O.ctx.rest();
    X.caption.say(text);
  }

  // Overview.qml's keys: arrows walk the workspaces (Up and Down change
  // monitor), Enter goes to the one the keyboard is on.
  const ORDER = MONITORS.flatMap((m) => m[1]);
  function onKey(O, e) {
    const t = e.target;
    if (t instanceof HTMLInputElement || t instanceof HTMLTextAreaElement || t instanceof HTMLButtonElement) return;
    const i = ORDER.indexOf(O.key);
    const mon = MONITORS.findIndex((m) => m[1].includes(O.key));
    const other = MONITORS[(mon + 1) % MONITORS.length][2];
    const to = { ArrowLeft: ORDER[i - 1], ArrowRight: ORDER[i + 1], ArrowUp: other, ArrowDown: other }[e.key];
    if (e.key === 'Enter') close(O, `Went to workspace ${O.key}, and the overview closed.`);
    else if (to) {
      O.key = to;
      render(O);
    } else return;
    e.preventDefault();
  }

  function overview(ctx) {
    const layer = ctx.layer('ex-dim', true);
    const O = { ctx, layer, wins: WINDOWS(), grid: h('div'), key: MONITORS[0][2] };
    const keys = ['Arrows', 'move', 'Enter', 'go', 'Esc', 'close'].map((k, i) => (i % 2 ? k : h('kbd', null, k)));
    const head = h('div', 'i-cc-head', [
      h('span', 'i-cc-badge', glyph('grid')),
      h('span', 'i-cc-heading', [h('b', null, 'Workspaces'), h('span', 'i-dim', 'Drag a window onto a workspace to move it.')]),
      h('span', 'xd-keys', keys),
    ]);
    layer.append(h('div', 'ex-card xd-ovc', [head, O.grid]));
    ctx.on(document, 'keydown', (e) => onKey(O, e));
    ctx.on(layer, 'pointermove', (e) => move(O, ctx.point(e)));
    ctx.on(layer, 'pointerup', () => drop(O));
    ctx.on(layer, 'click', (e) => {
      if (e.target === layer && !O.moved) close(O, 'Closed. A click outside the card closes the overview.');
      O.moved = false;
    });
    render(O);
    return O;
  }

  const get = (ctx) => ctx.ov || (ctx.ov = overview(ctx));
  const centre = (O, el) => {
    const r = O.ctx.rect(el);
    return { x: r.x + r.w / 2, y: r.y + r.h / 2 };
  };
  const point = (O, p) => {
    O.pt = O.pt || O.layer.appendChild(h('div', 'ex-pointer'));
    Object.assign(O.pt.style, { left: p.x + 'px', top: p.y + 'px' });
  };
  const WATCH = [
    (ctx) => {
      get(ctx);
      return 1000;
    },
    (ctx) => {
      const O = get(ctx);
      const p = centre(O, O.cells[2].firstChild);
      point(O, p);
      lift(O, O.wins[2], p);
      return 800;
    },
    (ctx) => {
      const O = get(ctx);
      const p = centre(O, O.cells[3]);
      point(O, p);
      move(O, p);
      return 900;
    },
    (ctx) => {
      const O = get(ctx);
      drop(O);
      return 2400;
    },
  ];

  X.view(
    'overview',
    (ctx) => {
      get(ctx);
      ctx.say('Drag a window onto another workspace to move it. A click on a window or a workspace goes there; Esc closes.');
    },
    { phone: 'watch', watch: WATCH }
  );
})();
