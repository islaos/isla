// Explorer demos: Capture on the desk: the bar over the frozen screen, a shot by drag or click on a window, a recording the pill times, a picked color.
(function () {
  'use strict';

  const { h, glyph, rv } = window.Isla;
  const X = window.IslaExplorer;
  const LINES = Object.assign({}, window.IslaSite.capture.LINES, {
    Open: 'Open shows it in Isla Viewer.',
  });

  // A copy of the desk without its layers, scaled by `k`, moved by (x, y).
  function copy(ctx, k, x, y) {
    const c = ctx.desk.cloneNode(true);
    c.querySelectorAll('.ex-layer,.ex-isla,.ex-coach').forEach((n) => n.remove());
    c.removeAttribute('id');
    c.className = 'thumb';
    c.style.cssText = `width:${ctx.W}px;height:${ctx.H}px;transform:translate(${x}px,${y}px) scale(${k})`;
    return c;
  }
  function thumb(ctx, r) {
    const k = Math.max(48 / r.w, 48 / r.h);
    return copy(ctx, k, (48 - r.w * k) / 2 - r.x * k, (48 - r.h * k) / 2 - r.y * k);
  }

  // The desk's known colors (desk.css): a window, three glows, the base.
  const GLOWS = [
    [0.12, 0.08, '#1E65AA'],
    [0.88, 0.92, '#FB9769'],
    [0.52, 0.58, '#49A2FE'],
  ];
  const wins = (ctx) => Array.from(ctx.desk.querySelectorAll(':scope > .ex-win'));
  const inside = (r, p) => p.x >= r.x && p.x <= r.x + r.w && p.y >= r.y && p.y <= r.y + r.h;
  function colorAt(ctx, p) {
    if (wins(ctx).some((w) => inside(ctx.rect(w), p))) return '#10141C';
    const g = GLOWS.find(([x, y]) => Math.hypot(p.x / ctx.W - x, p.y / ctx.H - y) < 0.16);
    return g ? g[2] : '#0D2C4D';
  }

  // hyprpicker's lens: the frozen screen at 4x around the pointer.
  function lens(C, p) {
    if (!C.lens) {
      C.lens = C.frozen.appendChild(h('div', null, [h('i'), h('b')]));
      C.lens.style.cssText = 'position:absolute;width:112px;height:112px;border-radius:50%;overflow:hidden;box-shadow:0 0 0 3px #fff;translate:-50% -50%';
      C.lens.lastChild.style.cssText = 'position:absolute;left:52px;top:52px;width:8px;height:8px;box-shadow:0 0 0 1px #fff';
    }
    C.lens.firstChild.style.transform = `translate(${56 - p.x * 4}px,${56 - p.y * 4}px) scale(4)`;
    Object.assign(C.lens.style, { left: p.x + 'px', top: p.y + 'px' });
    C.lens.hidden = false;
  }
  function startPick(C) {
    lens(C, { x: 0, y: 0 });
    C.lens.firstChild.replaceWith(copy(C.ctx, 4, 0, 0));
    C.lens.hidden = C.box.hidden = C.hint.hidden = C.picking = true;
    C.frozen.style.background = 'none';
    C.ctx.island.show('compact');
    C.ctx.say('Move over the desk: the lens zooms in. Click a pixel to pick its color.');
  }
  function pick(C, p) {
    const { ctx } = C;
    const hex = colorAt(ctx, p);
    C.off();
    ctx.island.define('x-capture-pick', { view: 'picked', hex });
    hold(C, 'x-capture-pick', 5000);
    ctx.say(`Picked **${hex}**: the hex is on the clipboard; rgb and hsl are a click away.`);
  }

  const HANDLES = ['0 0', '50% 0', '100% 0', '0 50%', '100% 50%', '0 100%', '50% 100%', '100% 100%'].map((p) => 'linear-gradient(#fff 0 0) ' + p + '/8px 8px no-repeat').join();
  function capture(ctx) {
    const island = ctx.island;
    const frozen = ctx.layer('ex-frozen', false);
    const box = h('div', 'ex-region');
    const hint = h('div', 'ex-coach', h('span', null, ['Drag a region or click a window', h('kbd', null, 'Esc')]));
    hint.style.top = '64px';
    const C = { ctx, frozen, box, hint, seconds: 0, tick: 0, back: 0 };
    frozen.append(box, hint);
    C.bar = island.define('x-capture', { view: 'capture', on: (kind, value) => onBar(C, kind, value) });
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
    C.arm = () => {
      ctx.cancel(C.back);
      C.set('screenshot', 'area');
      island.show('x-capture');
      frozen.hidden = false;
      frozen.style.background = '';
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
    C.back = C.ctx.later(() => C.ctx.island.show('compact'), ms);
  }
  function shot(C, r, what) {
    const { ctx } = C;
    C.off();
    const n = { summary: 'Screenshot captured', body: 'Copied, and saved to Pictures/Screenshots', actions: ['Open', 'Edit', 'Folder'], picture: thumb(ctx, r), when: 'now' };
    ctx.island.define('x-capture-note', { view: 'notification', notification: n, interactive: true, onAction: (a) => ctx.say(LINES[a]) });
    hold(C, 'x-capture-note', 7000);
    ctx.say(`Took ${what}: it is on the clipboard and in Pictures/Screenshots.` + (C.live ? ' Press **Print** for the bar again.' : ''));
  }

  function startRec(C) {
    const { ctx } = C;
    C.off();
    C.seconds = 0;
    C.rec = ctx.island.define('x-capture-rec', { view: 'recording', where: (C.region ? 'Region on DP-2' : 'DP-2') + ', with system audio', onStop: () => stopRec(C) });
    ctx.island.show('x-capture-rec');
    C.tick = ctx.every(() => C.rec.setTime(++C.seconds), 1000);
    ctx.say(`Recording ${C.region ? 'a region' : 'the monitor'} with system audio. The pill keeps the time; only Stop ends it.`);
  }
  // RecordNoteRow.qml: the pill's 56 px row; any button closes it.
  function stopRec(C) {
    const { ctx } = C;
    ctx.cancel(C.tick);
    const v = ctx.island.define('x-capture-saved', { view: 'recording' });
    const btn = (t) => Object.assign(h('button', 'i-n-action', t), { type: 'button', style: 'padding:0 12px', onclick: (e) => e.stopPropagation(ctx.say(LINES[t]), ctx.island.show('compact')) });
    const row = h('div', 'g-row', [glyph('record_circle', 'i-accent'), h('b', null, 'Recording saved'), ...['Open', 'Show in Files', 'Copy path'].map(btn)]);
    row.style.cssText = 'height:56px;padding:0 16px 0 20px';
    v.el.replaceChildren(rv(row, 80, '0.94'));
    Object.assign(v, { h: 56, radius: 28 });
    ctx.island.refit('x-capture-saved');
    hold(C, 'x-capture-saved', 7000);
    ctx.say('Saved to Videos/Isla. Super+Shift+R starts the next one with the same sound.');
  }

  function onBar(C, kind, value) {
    const { ctx } = C;
    if (kind === 'close') {
      C.off();
      ctx.island.show('compact');
      return ctx.say('Closed. Nothing was taken.');
    }
    if (kind === 'mode') {
      C.set(value, value === 'record' ? 'region' : 'area');
      return ctx.say(LINES[value === 'record' ? 'record' : 'area']);
    }
    if (kind === 'target' && value === 'monitor' && C.bar.mode === 'screenshot') return shot(C, { x: 0, y: 0, w: ctx.W, h: ctx.H }, 'the whole monitor');
    if (kind === 'target') C.set(C.bar.mode, value);
    if (kind === 'record') return startRec(C);
    if (kind === 'tool' && value === 'color') return startPick(C);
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
      const r = big || wins(ctx).map(ctx.rect).find((b) => inside(b, p));
      drag = null;
      if (C.target === 'region') return r ? keep(C, r) : C.set('record', 'region');
      if (big) return shot(C, r, 'a region');
      if (!r) return shot(C, { x: 0, y: 0, w: ctx.W, h: ctx.H }, 'the whole screen');
      C.draw(r, true);
      ctx.later(() => shot(C, r, 'a window'), ctx.reduced() ? 0 : 180);
    });
  }
  const keep = (C, r) => C.draw(r, false, true) || C.ctx.say('The region stays with its handles and size. **Record** starts it.');

  const get = (ctx) => ctx.cap || (ctx.cap = capture(ctx));
  const at = (ctx, x, y) => {
    const C = get(ctx);
    C.pt = C.pt || C.frozen.appendChild(h('div', 'ex-pointer'));
    Object.assign(C.pt.style, { left: x * ctx.W + 'px', top: y * ctx.H + 'px' });
    return C;
  };
  const R = (ctx, w, t) => ({ x: 0.55 * ctx.W, y: 0.3 * ctx.H, w: w * ctx.W, h: t * ctx.H });
  const P = (ctx, x, y) => ({ x: x * ctx.W, y: y * ctx.H });
  // The tour: a region recorded, then a color picked over a glow.
  const WATCH = [
    (ctx) => at(ctx, 0.55, 0.3).arm() || get(ctx).set('record', 'region') || 1000,
    (ctx) => at(ctx, 0.75, 0.5).draw(R(ctx, 0.2, 0.2)) || 600,
    (ctx) => keep(at(ctx, 0.92, 0.7), R(ctx, 0.37, 0.4)) || 1000,
    (ctx) => startRec(get(ctx)) || 2000,
    (ctx) => stopRec(get(ctx)) || 1600,
    (ctx) => {
      const C = get(ctx);
      C.arm();
      startPick(C);
      lens(at(ctx, 0.12, 0.06), P(ctx, 0.12, 0.06));
      return 1000;
    },
    (ctx) => pick(get(ctx), P(ctx, 0.12, 0.06)) || 1800,
  ];

  X.view(
    'capture',
    (ctx) => {
      const C = get(ctx);
      C.live = true;
      pointer(C);
      C.arm();
      ctx.on(ctx.island.body, 'click', () => ctx.island.current === 'compact' && !C.picking && C.arm());
      ctx.say('Drag across the desk for a region, or click a window. The bar has Record, Pick a color and the rest. Esc closes.');
      // While it records, only Stop ends it.
      return { escape: () => ctx.island.current === 'x-capture-rec' };
    },
    { phone: 'watch', watch: WATCH }
  );
})();
