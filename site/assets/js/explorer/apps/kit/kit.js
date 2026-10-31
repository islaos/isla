// The parts Isla's native apps share in the explorer (Mail, Calendar): pill and circle buttons, key caps and hints, avatars, empty states, the toast.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;

  // PillButton.qml (34, small 28): fill, accent or ghost, a glyph, a key cap.
  // opts: { text, glyph, key, accent, ghost, danger, small, label, onClick, cls }.
  function pill(opts) {
    const o = opts || {};
    const mods = [o.accent && 'is-accent', o.ghost && 'is-ghost', o.danger && 'is-danger', o.small && 'is-small'];
    const b = h('button', ['ik-pill'].concat(mods.filter(Boolean), o.cls || []).join(' '), [
      o.glyph ? glyph(o.glyph) : null,
      o.text ? h('span', null, o.text) : null,
      o.key ? keycap(o.key) : null,
    ]);
    b.type = 'button';
    if (o.label) b.setAttribute('aria-label', o.label);
    if (o.onClick) b.addEventListener('click', (e) => { e.stopPropagation(); o.onClick(e); });
    return b;
  }

  // CircleButton.qml: a round glyph button with its tooltip as the label.
  // opts: { glyph, label, size, glyphSize, dim, lit, quiet, onClick, cls }.
  function circle(opts) {
    const o = opts || {};
    const mods = [o.dim && 'is-dim', o.lit && 'is-lit', o.quiet && 'is-quiet'];
    const b = h('button', ['ik-circle'].concat(mods.filter(Boolean), o.cls || []).join(' '), glyph(o.glyph));
    b.type = 'button';
    b.title = o.label || '';
    b.setAttribute('aria-label', o.label || '');
    b.style.setProperty('--size', (o.size || 34) + 'px');
    b.style.setProperty('--glyph', (o.glyphSize || 17) + 'px');
    if (o.onClick) b.addEventListener('click', (e) => { e.stopPropagation(); o.onClick(e); });
    return b;
  }

  // KeyCap.qml: 18 px, radius 5, the key in bold.
  const keycap = (key) => h('kbd', 'ik-cap', key);

  // KeyHint.qml: the caps, then what they do.
  const keyHint = (keys, text) => h('span', 'ik-hint', keys.map(keycap).concat(h('span', null, text)));

  function hueOf(text) {
    let x = 0;
    for (const ch of String(text || '')) x = (x * 31 + ch.codePointAt(0)) % 360;
    return x;
  }
  function initials(text) {
    const words = String(text || '?').replace(/[^\p{L}\p{N}\s]/gu, ' ').trim().split(/\s+/).filter(Boolean);
    if (!words.length) return '?';
    return (words[0][0] + (words.length > 1 ? words[words.length - 1][0] : '')).toUpperCase();
  }

  // Avatar.qml: initials on a hue of the name.
  function avatar(name, size) {
    const a = h('span', 'ik-avatar', initials(name));
    a.style.setProperty('--size', (size || 28) + 'px');
    a.style.setProperty('--hue', String(hueOf(name)));
    a.setAttribute('aria-hidden', 'true');
    return a;
  }

  // EmptyState.qml: a glyph in a soft circle, a title, a line.
  function empty(opts) {
    return h('div', 'ik-empty' + (opts.warn ? ' is-warn' : ''), [
      h('span', 'ik-empty-glyph', glyph(opts.glyph)),
      h('b', null, opts.title),
      opts.text ? h('p', null, opts.text) : null,
    ]);
  }

  // MailToast.qml / AppToast.qml: 36 high over the foot; 2.6 s, 6 s with an action.
  function toast() {
    const label = h('span', 'ik-toast-text');
    const act = h('button', 'ik-toast-act');
    act.type = 'button';
    const el = h('div', 'ik-toast', [label, act]);
    el.setAttribute('role', 'status');
    let timer = 0;
    let action = null;
    const hide = () => {
      clearTimeout(timer);
      timer = 0;
      action = null;
      el.classList.remove('is-on');
    };
    act.addEventListener('click', (e) => {
      e.stopPropagation();
      const run = action;
      hide();
      if (run) run();
    });
    function show(text, actionLabel, run) {
      label.textContent = text;
      act.textContent = actionLabel || '';
      act.hidden = !actionLabel;
      action = run || null;
      el.classList.remove('is-on');
      void el.offsetWidth;
      el.classList.add('is-on');
      clearTimeout(timer);
      timer = setTimeout(hide, actionLabel ? 6000 : 2600);
    }
    // The action while the toast shows (z runs it in Mail).
    const live = () => (timer ? action : null);
    return { el, show, hide, live };
  }

  // Scrolls `box` (never the page) so `item` shows, with `pad` px to spare.
  function reveal(box, item, pad) {
    const p = pad || 0;
    const b = box.getBoundingClientRect();
    const r = item.getBoundingClientRect();
    if (r.top - p < b.top) box.scrollTop -= b.top - r.top + p;
    else if (r.bottom + p > b.bottom) box.scrollTop += r.bottom - b.bottom + p;
  }

  // A text field typing right now keeps its keys (MailView's `typing`).
  const typing = (e) => {
    const t = e.target;
    return !!t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.isContentEditable);
  };

  window.IslaParts.appKit = { pill, circle, keycap, keyHint, avatar, empty, toast, typing, reveal, hueOf, initials };
})();
