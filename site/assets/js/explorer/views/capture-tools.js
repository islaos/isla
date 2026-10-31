// Capture's screen tools on the desk: Annotate (pens, arrows and boxes drawn on the frozen screen), Text from a region, and Pick a color by its keys.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const X = window.IslaExplorer;
  const NS = 'http://www.w3.org/2000/svg';

  const TOOLS = [
    ['pen', 'pen', 'Pen'],
    ['marker', h('i', 'x-hl'), 'Highlighter'],
    ['arrow', 'up', 'Arrow'],
    ['box', h('i'), 'Box'],
  ];
  const COLORS = ['#fb9769', '#49a2fe', '#5ccf8f', '#ffffff'];

  function svgEl(tag, attrs) {
    const el = document.createElementNS(NS, tag);
    Object.keys(attrs).forEach((k) => el.setAttribute(k, attrs[k]));
    return el;
  }

  // One stroke as the pointer moves: a path, a line with its head, a box.
  function shape(A, p) {
    const s = A.start;
    const base = { stroke: A.color, 'stroke-width': A.tool === 'marker' ? 16 : 5, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', fill: 'none' };
    if (A.tool === 'marker') base['stroke-opacity'] = 0.45;
    if (A.tool === 'pen' || A.tool === 'marker') {
      A.d += ` L${p.x} ${p.y}`;
      return svgEl('path', Object.assign(base, { d: A.d }));
    }
    if (A.tool === 'box') return svgEl('rect', Object.assign(base, { x: Math.min(s.x, p.x), y: Math.min(s.y, p.y), width: Math.abs(p.x - s.x), height: Math.abs(p.y - s.y), rx: 6 }));
    const a = Math.atan2(p.y - s.y, p.x - s.x);
    const wing = (d) => `${p.x - 18 * Math.cos(a + d)} ${p.y - 18 * Math.sin(a + d)}`;
    return svgEl('path', Object.assign(base, { d: `M${s.x} ${s.y} L${p.x} ${p.y} M${wing(0.5)} L${p.x} ${p.y} L${wing(-0.5)}` }));
  }

  function bar(A) {
    const btn = (face, label, run, cls) => {
      const b = h('button', cls || 'x-tb', typeof face === 'string' ? glyph(face) : face);
      Object.assign(b, { type: 'button', title: label, onclick: run });
      b.setAttribute('aria-label', label);
      return b;
    };
    const tools = TOOLS.map(([id, face, label]) => btn(face, label, () => set(A, { tool: id })));
    const dots = COLORS.map((c) => {
      const b = btn(h('span'), 'Color ' + c, () => set(A, { color: c }), 'x-dot');
      b.style.background = c;
      return b;
    });
    A.copy = btn('copy', 'Copy', () => {
      A.copy.replaceChildren(glyph('check'), 'Copied');
      A.ctx.say('Copied; the screen stays frozen to draw more.');
    }, 'x-tb x-wide');
    A.copy.append('Copy');
    const undo = btn('undo', 'Undo', () => A.svg.lastChild && A.svg.lastChild.remove());
    const done = btn('check', 'Done', () => finish(A), 'x-tb x-wide is-accent');
    done.append('Done');
    A.tools = tools;
    A.dots = dots;
    A.ctx.layer('is-passive', true).append(h('div', 'x-ann', [...tools, h('span', 'x-div'), ...dots, h('span', 'x-div'), undo, A.copy, done]));
  }
  function set(A, change) {
    Object.assign(A, change);
    A.tools.forEach((b, i) => b.classList.toggle('is-on', TOOLS[i][0] === A.tool));
    A.dots.forEach((b, i) => b.classList.toggle('is-on', COLORS[i] === A.color));
  }
  function finish(A) {
    const ink = A.svg.cloneNode(true);
    X.rest();
    X.open('shot-monitor', { extra: [ink] });
  }

  X.view('annotate', (ctx) => {
    const frozen = ctx.layer('ex-frozen ex-draw', false);
    const svg = svgEl('svg', { class: 'ex-inkl', viewBox: `0 0 ${ctx.W} ${ctx.H}` });
    frozen.append(svg);
    const A = { ctx, svg, tool: 'pen', color: COLORS[0], start: null, cur: null, d: '' };
    bar(A);
    set(A, {});
    ctx.on(frozen, 'pointerdown', (e) => {
      frozen.setPointerCapture(e.pointerId);
      A.start = ctx.point(e);
      A.d = `M${A.start.x} ${A.start.y}`;
      A.cur = null;
    });
    ctx.on(frozen, 'pointermove', (e) => {
      if (!A.start) return;
      const next = shape(A, ctx.point(e));
      if (A.cur) A.cur.replaceWith(next);
      else svg.append(next);
      A.cur = next;
    });
    ctx.on(frozen, 'pointerup', () => (A.start = null));
    ctx.say('The screen is frozen. Pick a pen, an arrow or a box and a color, then draw. **Done** saves it, copied too; Esc leaves.');
  });

  // Text from a region: a drag over a window reads its lines.
  X.view('text', (ctx) => {
    const frozen = ctx.layer('ex-frozen', false);
    const box = frozen.appendChild(h('div', 'ex-region'));
    box.hidden = true;
    let s = null;
    let r = null;
    ctx.on(frozen, 'pointerdown', (e) => {
      frozen.setPointerCapture(e.pointerId);
      s = ctx.point(e);
    });
    ctx.on(frozen, 'pointermove', (e) => {
      if (!s) return;
      const p = ctx.point(e);
      r = { x: Math.min(s.x, p.x), y: Math.min(s.y, p.y), w: Math.abs(p.x - s.x), h: Math.abs(p.y - s.y) };
      box.hidden = false;
      Object.assign(box.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px' });
    });
    ctx.on(frozen, 'pointerup', () => {
      if (!s) return;
      s = null;
      frozen.hidden = true;
      const lines = r && r.h > 8 ? Math.max(1, Math.round(r.h / 22)) : 0;
      const view = ctx.island.define('x-ocr', { view: 'picked', hex: '' });
      view.el.firstChild.replaceChildren(glyph('text_recognition', 'i-accent'), h('b', null, lines ? lines + (lines > 1 ? ' lines' : ' line') + ' copied' : 'No text found'), h('span', 'i-dim', 'por, eng'));
      ctx.island.refit('x-ocr');
      ctx.island.show('x-ocr');
      ctx.later(() => X.rest(), 4000);
      ctx.say(lines ? 'Tesseract read it, in Portuguese and English: the text is on the clipboard, out of its history.' : 'Nothing readable there. Drag over a window with text.');
    });
    ctx.say('The screen is frozen: drag over any text, like Ghostty or the Chrome page. Esc leaves.');
  });
})();
