// The desk's invented app windows on four workspaces: focus, drag, maximize, close and reopen, the recency the switcher reads, and the workspace on screen.
(function () {
  'use strict';

  const { h, glyph, appIcon } = window.Isla;
  const X = window.IslaExplorer;
  const desk = X.desk;

  // Each window's place as fractions of the desk, below the pill and its
  // coach chips (which end 96 px down); `ws` its workspace.
  const WINDOWS = [
    { id: 'ghostty', app: 'Ghostty', icon: 'ghostty', glyph: 'console', ws: 1, r: [0.02, 0.145, 0.47, 0.82] },
    { id: 'chrome', app: 'Google Chrome', icon: 'chrome', glyph: 'chrome', ws: 1, r: [0.51, 0.145, 0.47, 0.82] },
    { id: 'vscode', app: 'Visual Studio Code', icon: 'vscode', glyph: 'code_json', ws: 2, r: [0.06, 0.145, 0.88, 0.8] },
    { id: 'obsidian', app: 'Obsidian', icon: 'obsidian', glyph: 'document', ws: 3, r: [0.14, 0.145, 0.72, 0.8] },
  ];
  const WORKSPACES = [1, 2, 3, 4];
  const recency = WINDOWS.map((w) => w.id);
  let top = 10;

  const byId = (id) => WINDOWS.find((w) => w.id === id);
  const shown = (w) => w.open && w.ws === X.state.ws;

  function place(w) {
    const { W, H, phone } = desk;
    // A phone tiles nothing: every window fills the same frame, the focused
    // one on top, as a maximized stack reads on a narrow screen.
    const [x, y, ww, hh] = phone ? [0.03, 0.1, 0.94, 0.87] : w.r;
    const s = w.el.style;
    if (w.max) Object.assign(s, { left: '8px', top: '8px', width: W - 16 + 'px', height: H - 16 + 'px' });
    else Object.assign(s, { left: (w.x ?? x * W) + 'px', top: (w.y ?? y * H) + 'px', width: ww * W + 'px', height: hh * H + 'px' });
  }

  // A phone shows only the focused window of the workspace: stacked
  // translucent windows would read through each other.
  function paint() {
    const front = recency.map(byId).find(shown);
    WINDOWS.forEach((w) => {
      w.el.hidden = !shown(w) || (desk.phone && w !== front);
      w.el.classList.toggle('is-max', !!w.max);
      w.el.classList.toggle('is-focus', recency[0] === w.id);
      place(w);
    });
    X.emit('windows');
  }

  function button(icon, label, run) {
    const b = h('button', 'ex-wbtn', glyph(icon));
    b.type = 'button';
    b.title = label;
    b.setAttribute('aria-label', label);
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      run();
    });
    return b;
  }

  // The header drags the window and a double click maximizes it; its
  // buttons stand in for the host's own Hyprland binds.
  function drag(w, head) {
    let start = null;
    head.addEventListener('pointerdown', (e) => {
      if (e.button !== 0 || e.target.closest('button, input') || w.max) return;
      const r = { x: parseFloat(w.el.style.left), y: parseFloat(w.el.style.top) };
      start = { px: e.clientX, py: e.clientY, r };
      head.setPointerCapture(e.pointerId);
    });
    head.addEventListener('pointermove', (e) => {
      if (!start) return;
      const k = desk.k;
      w.x = Math.max(-w.el.offsetWidth + 80, Math.min(desk.W - 80, start.r.x + (e.clientX - start.px) / k));
      w.y = Math.max(0, Math.min(desk.H - 40, start.r.y + (e.clientY - start.py) / k));
      place(w);
    });
    const end = () => (start = null);
    head.addEventListener('pointerup', end);
    head.addEventListener('pointercancel', end);
    head.addEventListener('dblclick', (e) => !e.target.closest('button') && X.win.toggleMax(w.id));
  }

  function build(w) {
    const content = X.winApps[w.id](w);
    const head = h('div', 'ex-wh', [appIcon(w.icon, 16), h('b', null, w.app), content.title || null, h('span', 'ex-wsp')]);
    head.append(button('window_maximize', 'Maximize', () => X.win.toggleMax(w.id)), button('close', 'Close', () => X.win.close(w.id)));
    w.el = h('div', 'ex-win ex-wl', [head, content.el]);
    w.el.dataset.id = w.id;
    w.el.setAttribute('role', 'group');
    w.el.setAttribute('aria-label', w.app);
    w.body = content;
    w.open = true;
    w.el.addEventListener('pointerdown', () => X.win.focus(w.id, true), true);
    drag(w, head);
    host.append(w.el);
  }

  X.win = {
    list: WINDOWS,
    workspaces: WORKSPACES,
    byId,
    // Open windows, most recent first (the switcher's order).
    recent: () => recency.map(byId).filter((w) => w.open),
    focused: () => X.win.recent().find(shown) || null,
    // Focus: to the front, and its workspace on screen.
    focus(id, quiet) {
      const w = byId(id);
      if (!w || !w.open) return;
      recency.splice(recency.indexOf(id), 1);
      recency.unshift(id);
      w.el.style.zIndex = ++top;
      if (w.ws !== X.state.ws) X.win.go(w.ws, true);
      paint();
      if (!quiet) X.say(`**${w.app}** has the keyboard, on workspace ${w.ws}.`);
    },
    toggleMax(id) {
      const w = byId(id);
      w.max = !w.max;
      X.win.focus(id, true);
      X.say(w.max ? `${w.app} maximized: a moving wallpaper behind it pauses.` : `${w.app} restored.`);
    },
    close(id) {
      const w = byId(id);
      w.open = false;
      w.max = false;
      paint();
      X.say(`${w.app} closed. Open it again from the launcher (tap **Super**).`);
    },
    // From the launcher: reopens a closed window on the workspace on screen.
    open(id) {
      const w = byId(id);
      if (!w.open) Object.assign(w, { open: true, ws: X.state.ws, x: undefined, y: undefined });
      X.win.focus(id, true);
    },
    move(id, ws) {
      byId(id).ws = ws;
      paint();
    },
    go(ws, quiet) {
      if (!WORKSPACES.includes(ws)) return;
      X.set('ws', ws);
      paint();
      X.pill.flash(ws);
      if (!quiet) X.say(`Workspace ${ws}${WINDOWS.some((w) => w.open && w.ws === ws) ? '' : ', empty'}.`);
    },
    // A maximized window on the workspace on screen pauses the wallpaper.
    maximized: () => WINDOWS.some((w) => shown(w) && w.max),
    paint,
  };

  // The windows' own stacking context, under the island and the layers.
  const host = h('div', 'ex-wins');
  desk.under.before(host);
  desk.el.querySelectorAll('.ex-win').forEach((n) => n.remove());
  WINDOWS.forEach(build);
  WINDOWS.slice().reverse().forEach((w) => (w.el.style.zIndex = ++top));
  paint();
})();
