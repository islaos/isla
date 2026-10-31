// Capture on the desk: the bar over the frozen screen, a shot by drag, window click or monitor, a recording the pill times, a picked color.
(function () {
  'use strict';

  const { h, glyph, rv } = window.Isla;
  const X = window.IslaExplorer;
  const LINES = window.IslaSite.capture.LINES;

  // A copy of the desk without its layers, scaled by `k`, moved by (x, y).
  function copy(ctx, k, x, y, extra) {
    const c = ctx.desk.cloneNode(true);
    c.querySelectorAll('.ex-layer,.ex-isla,.ex-coach,.dk-blayer,.dk-goo-layer').forEach((n) => n.remove());
    if (extra) c.append(...extra.map((n) => n.cloneNode(true)));
    c.removeAttribute('id');
    c.className = 'thumb';
    c.style.cssText = `width:${ctx.W}px;height:${ctx.H}px;transform:translate(${x}px,${y}px) scale(${k})`;
    return c;
  }
  function thumb(ctx, r, extra) {
    const k = Math.max(48 / r.w, 48 / r.h);
    return copy(ctx, k, (48 - r.w * k) / 2 - r.x * k, (48 - r.h * k) / 2 - r.y * k, extra);
  }

  // The desk's known colors (desk.css): a window, three glows, the base.
  const GLOWS = [
    [0.12, 0.08, '#1E65AA'],
    [0.88, 0.92, '#FB9769'],
    [0.52, 0.58, '#49A2FE'],
  ];
  const inside = (r, p) => p.x >= r.x && p.x <= r.x + r.w && p.y >= r.y && p.y <= r.y + r.h;
  function colorAt(ctx, p) {
    if (ctx.windows().some((w) => inside(ctx.rect(w), p))) return X.state.dark ? '#10141C' : '#F9FAFC';
    const g = GLOWS.find(([x, y]) => Math.hypot(p.x / ctx.W - x, p.y / ctx.H - y) < 0.16);
    return g ? g[2] : '#0D2C4D';
  }

  // hyprpicker's lens: the frozen screen at 4x around the pointer.
  function lens(C, p) {
    if (!C.lens) {
      C.lens = C.frozen.appendChild(h('div', 'ex-lens', [copy(C.ctx, 4, 0, 0), h('b')]));
    }
    C.lens.firstChild.style.transform = `translate(${56 - p.x * 4}px,${56 - p.y * 4}px) scale(4)`;
    Object.assign(C.lens.style, { left: p.x + 'px', top: p.y + 'px' });
    C.lens.hidden = false;
  }
  function startPick(C) {
    lens(C, { x: C.ctx.W / 2, y: C.ctx.H / 2 });
    C.box.hidden = C.hint.hidden = C.picking = true;
    C.frozen.classList.add('is-picking');
    X.pill.deck.showDeck();
    C.ctx.say('Move over the desk: the lens zooms in. Click a pixel to pick its color.');
  }
  function pick(C, p) {
    const hex = colorAt(C.ctx, p);
    C.off();
    C.ctx.island.define('x-capture-pick', { view: 'picked', hex });
    hold(C, 'x-capture-pick', 5000);
    C.ctx.say(`Picked **${hex}**: the hex is on the clipboard; rgb and hsl are a click away.`);
  }

  const HANDLES = ['0 0', '50% 0', '100% 0', '0 50%', '100% 50%', '0 100%', '50% 100%', '100% 100%'].map((p) => 'linear-gradient(#fff 0 0) ' + p + '/8px 8px no-repeat').join();
  function capture(ctx) {
    const frozen = ctx.layer('ex-frozen', false);
    const box = h('div', 'ex-region');
    const hint = h('div', 'ex-coach ex-cap-hint', h('span', null, ['Drag a region or click a window', h('kbd', null, 'Esc')]));
    const C = { ctx, frozen, box, hint, seconds: 0, tick: 0, back: 0 };
    frozen.append(box, hint);
    C.bar = ctx.island.define('x-capture', { view: 'capture', on: (kind, value) => onBar(C, kind, value) });
    C.recBtn = C.bar.el.querySelector('.i-cap-record');
    // A recording's region stays, with its handles and size, until Record.
    C.draw = (r, win, keep) => {
      box.hidden = false;
      hint.hidden = true;
      box.classList.toggle('is-window', !!win);
      Object.assign(box.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px', background: keep ? HANDLES : '' });
      box.replaceChildren(keep ? h('span', 'ex-region-size', Math.round(r.w) + ' \u00d7 ' + Math.round(r.h)) : '');
      C.region = keep && r;
      C.recBtn.disabled = C.target === 'region' && !C.region;
    };
    // Record picks Region: Record waits for a region, or Monitor.
    C.set = (mode, target) => {
      C.bar.setMode(mode);
      C.bar.setTarget((C.target = target));
      box.hidden = true;
      hint.hidden = target === 'monitor';
      C.region = null;
      C.recBtn.disabled = target === 'region';
    };
    C.arm = (mode, target) => {
      ctx.cancel(C.back);
      C.set(mode || 'screenshot', target || 'area');
      ctx.island.show('x-capture');
      frozen.hidden = false;
      frozen.classList.remove('is-picking');
      C.picking = false;
    };
    C.off = () => {
      frozen.hidden = true;
      if (C.lens) C.lens.hidden = true;
    };
    return C;
  }

  function hold(C, name, ms) {
    C.ctx.island.show(name);
    C.back = C.ctx.later(() => X.rest(), ms);
  }

  // The shot's notification: Open in Isla Viewer, Edit in Annotate, Folder in Files.
  const ACTIONS = {
    Open: () => X.apps.open('viewer'),
    Edit: () => X.open('annotate'),
    Folder: () => X.apps.open('files', { path: 'Pictures/Screenshots' }),
  };
  function shot(C, r, what, extra) {
    const { ctx } = C;
    C.off();
    const n = { summary: extra ? 'Annotated screenshot' : 'Screenshot captured', body: 'Copied, and saved to Pictures/Screenshots', actions: ['Open', 'Edit', 'Folder'], picture: thumb(ctx, r, extra), when: 'now' };
    ctx.island.define('x-capture-note', { view: 'notification', notification: n, interactive: true, onAction: (a) => ACTIONS[a]() });
    hold(C, 'x-capture-note', 7000);
    ctx.say(`Took ${what}: it is on the clipboard and in Pictures/Screenshots. **Open**, **Edit** or **Folder** act on it.`);
  }

  function startRec(C) {
    const { ctx } = C;
    C.off();
    C.seconds = 0;
    C.rec = ctx.island.define('x-capture-rec', { view: 'recording', where: (C.region ? 'Region on DP-2' : 'DP-2') + ', with system audio', onStop: () => stopRec(C) });
    ctx.island.show('x-capture-rec');
    C.tick = ctx.every(() => C.rec.setTime(++C.seconds), 1000);
    ctx.say(`Recording ${C.region ? 'a region' : 'the monitor'} with system audio. The pill keeps the time; **Stop** (or the same keys) ends it.`);
  }
  // RecordNoteRow.qml: the pill's 56 px row; any button closes it.
  const SAVED = { Open: () => X.apps.open('viewer'), 'Show in Files': () => X.apps.open('files', { path: 'Videos/Isla' }), 'Copy path': () => X.rest() };
  function stopRec(C) {
    const { ctx } = C;
    ctx.cancel(C.tick);
    const v = ctx.island.define('x-capture-saved', { view: 'recording' });
    const btn = (t) => Object.assign(h('button', 'i-n-action ex-saved-btn', t), { type: 'button', onclick: (e) => e.stopPropagation(ctx.say(LINES[t] || ''), SAVED[t]()) });
    const row = h('div', 'g-row ex-saved', [glyph('record_circle', 'i-accent'), h('b', null, 'Recording saved'), ...['Open', 'Show in Files', 'Copy path'].map(btn)]);
    v.el.replaceChildren(rv(row, 80, '0.94'));
    Object.assign(v, { h: 56, radius: 28 });
    ctx.island.refit('x-capture-saved');
    hold(C, 'x-capture-saved', 7000);
    ctx.say('Saved to Videos/Isla. Super+Shift+R starts the next one with the same sound.');
  }

  function onBar(C, kind, value) {
    const { ctx } = C;
    if (kind === 'close') {
      X.rest();
      return X.say('Closed. Nothing was taken.');
    }
    if (kind === 'mode') {
      C.set(value, value === 'record' ? 'region' : 'area');
      return ctx.say(LINES[value === 'record' ? 'record' : 'area']);
    }
    if (kind === 'target' && value === 'monitor' && C.bar.mode === 'screenshot') return shot(C, { x: 0, y: 0, w: ctx.W, h: ctx.H }, 'the whole monitor');
    if (kind === 'target') C.set(C.bar.mode, value);
    if (kind === 'record') return startRec(C);
    if (kind === 'tool' && value === 'color') return startPick(C);
    if (kind === 'tool') return X.open(value);
    ctx.say(LINES[value || kind]);
  }

  // A drag takes a region, a click a window; recording, either one stays.
  function pointer(C) {
    const { ctx, frozen } = C;
    let drag = null;
    ctx.on(frozen, 'pointerdown', (e) => {
      if (C.picking) return pick(C, ctx.point(e));
      if (C.target === 'monitor') return;
      frozen.setPointerCapture(e.pointerId);
      drag = { s: ctx.point(e), r: null };
    });
    ctx.on(frozen, 'pointermove', (e) => {
      if (C.picking) return lens(C, ctx.point(e));
      if (!drag) return;
      const p = ctx.point(e);
      const s = drag.s;
      drag.r = { x: Math.min(s.x, p.x), y: Math.min(s.y, p.y), w: Math.abs(p.x - s.x), h: Math.abs(p.y - s.y) };
      if (drag.r.w > 4 || drag.r.h > 4) C.draw(drag.r);
    });
    ctx.on(frozen, 'pointerup', (e) => {
      if (!drag) return;
      const p = ctx.point(e);
      const big = drag.r && drag.r.w > 8 && drag.r.h > 8 && drag.r;
      const r = big || ctx.windows().map(ctx.rect).find((b) => inside(b, p));
      drag = null;
      if (C.target === 'region') return r ? keep(C, r) : C.set('record', 'region');
      if (big) return shot(C, r, 'a region');
      if (!r) return shot(C, { x: 0, y: 0, w: ctx.W, h: ctx.H }, 'the whole screen');
      C.draw(r, true);
      ctx.later(() => shot(C, r, 'a window'), ctx.reduced() ? 0 : 180);
    });
  }
  const keep = (C, r) => C.draw(r, false, true) || C.ctx.say('The region stays with its handles and size. **Record** starts it.');

  // Print and Super+Shift+S open the bar; the other keys act at once.
  function live(ctx) {
    const C = capture(ctx);
    pointer(C);
    C.arm(ctx.detail.mode, ctx.detail.target);
    ctx.say('Drag across the desk for a region, or click a window. The bar has Record, Pick a color and the rest. Esc closes.');
    // While it records, only Stop ends it.
    // The same keys again stop a recording (`again`).
    return { escape: () => ctx.island.current === 'x-capture-rec', again: () => ctx.island.current === 'x-capture-rec' && stopRec(C) };
  }
  const focusedRect = (ctx) => {
    const w = X.win.focused();
    return w ? ctx.rect(w.el) : { x: 0, y: 0, w: ctx.W, h: ctx.H };
  };
  X.view('capture', live);
  X.view('shot-monitor', (ctx) => {
    const extra = ctx.detail.extra;
    shot(capture(ctx), { x: 0, y: 0, w: ctx.W, h: ctx.H }, extra ? 'the annotated screen' : 'the whole monitor, at once', extra);
  });
  X.view('color', (ctx) => {
    const C = capture(ctx);
    pointer(C);
    C.arm();
    startPick(C);
  });
  X.view('shot-window', (ctx) => shot(capture(ctx), focusedRect(ctx), `the focused window (${(X.win.focused() || { app: 'none' }).app})`));
  X.view('record-region', (ctx) => {
    const handle = live(Object.assign(ctx, { detail: { mode: 'record', target: 'region' } }));
    ctx.say('Drag the region to record, or click a window; then **Record**. The pill keeps the time.');
    return handle;
  });
  X.view('record-monitor', (ctx) => {
    const C = capture(ctx);
    C.set('record', 'monitor');
    startRec(C);
    return { escape: () => ctx.island.current === 'x-capture-rec', again: () => ctx.island.current === 'x-capture-rec' && stopRec(C) };
  });
  X.capture = { thumb, colorAt };
})();
