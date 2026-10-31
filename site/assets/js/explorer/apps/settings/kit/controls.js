// The Settings app's controls, as shell/settings and control/parts draw them: switch, segmented, pill button, keycap, field, chip and slider.
(function () {
  'use strict';

  const { G, h } = window.Isla;

  // A glyph by the island's name or the feature registry's (Theme.glyph).
  function g(name, cls) {
    const F = window.IslaFeatures;
    const node = h('span', 'ig' + (cls ? ' ' + cls : ''), G[name] || (F && F.glyphs[name]) || '');
    node.setAttribute('aria-hidden', 'true');
    return node;
  }

  // `key` names a control so a redrawn page can give it the focus back.
  function keyed(node, key) {
    if (key) node.dataset.k = key;
    return node;
  }

  function button(cls, children, onClick, key) {
    const b = keyed(h('button', cls, children), key);
    b.type = 'button';
    if (onClick) b.addEventListener('click', onClick);
    return b;
  }

  // settings/Toggle.qml: 36 x 22, the knob slides right on the accent.
  function toggle(label, on, onChange, key) {
    const b = button('st-toggle', h('i'), null, key);
    b.setAttribute('role', 'switch');
    b.setAttribute('aria-label', label);
    const set = (value) => {
      on = value;
      b.setAttribute('aria-checked', String(on));
    };
    set(!!on);
    b.addEventListener('click', () => {
      set(!on);
      onChange(on);
    });
    return { el: b, set };
  }

  // settings/Segmented.qml: the chosen value raised on the overlay, bold;
  // Left and Right move the choice. `options` is [[value, label, glyph?]].
  function seg(label, options, value, onPick, key) {
    const el = keyed(h('div', 'st-seg'), key);
    el.setAttribute('role', 'radiogroup');
    el.setAttribute('aria-label', label);
    const items = options.map(([v, text, glyph]) => {
      const b = button('st-seg-item', [glyph ? g(glyph) : null, h('span', null, text)]);
      b.dataset.label = text;
      b.setAttribute('role', 'radio');
      b.addEventListener('click', () => choose(v, true));
      el.append(b);
      return { v, b };
    });
    function paint() {
      for (const it of items) {
        const on = it.v === value;
        it.b.setAttribute('aria-checked', String(on));
        it.b.tabIndex = on ? 0 : -1;
      }
    }
    function choose(v, report) {
      if (v === value) return;
      value = v;
      paint();
      if (report) onPick(v);
    }
    el.addEventListener('keydown', (e) => {
      const dir = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
      if (!dir) return;
      e.preventDefault();
      const i = items.findIndex((it) => it.v === value);
      const next = items[Math.max(0, Math.min(items.length - 1, i + dir))];
      choose(next.v, true);
      next.b.focus();
    });
    paint();
    return el;
  }

  // control/parts/PillButton.qml: quiet on the fill, primary on the accent,
  // destructive on danger; `small` is 32 tall.
  function pill(text, opts) {
    const o = opts || {};
    const cls = 'st-pill' + (o.primary ? ' is-primary' : '') + (o.danger ? ' is-danger' : '') + (o.small ? ' is-small' : '');
    const b = button(cls, [o.glyph ? g(o.glyph) : null, h('span', null, text), o.after ? g(o.after) : null], o.onClick, o.key);
    if (o.disabled) b.disabled = true;
    return b;
  }

  // control/display/Keycap.qml: "Super+Shift+O" on the fill.
  function keycap(text) {
    return h('kbd', 'st-keycap', text);
  }

  // The concept's `.field`: 40 high, the leading glyph, the accent ring on
  // focus and the danger ring on an error. Enter reports the text.
  function field(o) {
    const input = keyed(h('input', 'st-field-input'), o.key);
    Object.assign(input, { type: o.type || 'text', value: o.value || '', placeholder: o.placeholder || '', spellcheck: false });
    input.setAttribute('aria-label', o.label);
    input.autocomplete = 'off';
    const el = h('label', 'st-field', [o.glyph ? g(o.glyph, 'st-field-glyph') : null, input]);
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && o.onEnter) {
        e.preventDefault();
        o.onEnter(input.value.trim(), input);
      } else if (e.key === 'Escape' && input.value) {
        e.stopPropagation();
        input.value = '';
        if (o.onInput) o.onInput('');
      }
    });
    if (o.onInput) input.addEventListener('input', () => o.onInput(input.value));
    return { el, input, fail: (on) => el.classList.toggle('is-failed', !!on) };
  }

  // settings/Chip.qml: a glyph (or its place number) and a name on a 28 px
  // pill, lit with the accent tint when on.
  function chip(text, o) {
    const lead = o.place ? h('b', 'st-chip-place', String(o.place)) : o.glyph ? g(o.glyph) : null;
    const b = button('st-chip' + (o.on ? ' is-on' : ''), [lead, h('span', null, text)], o.onClick, o.key);
    b.setAttribute('aria-pressed', String(!!o.on));
    if (o.faded) b.classList.add('is-faded');
    return b;
  }

  // control/parts/SliderRow.qml: the glyph button, the slider and its value.
  function slider(o) {
    const input = keyed(h('input', 'st-range'), o.key);
    Object.assign(input, { type: 'range', min: 0, max: 100, value: o.value });
    input.setAttribute('aria-label', o.label);
    const value = h('span', 'st-slide-value');
    const paint = () => {
      input.style.setProperty('--v', input.value + '%');
      value.textContent = o.text(+input.value);
    };
    input.addEventListener('input', () => {
      paint();
      if (o.onInput) o.onInput(+input.value);
    });
    const lead = o.onButton ? button('st-slide-btn', g(o.glyph), o.onButton) : h('span', 'st-slide-btn is-label', g(o.glyph));
    if (o.onButton) lead.setAttribute('aria-label', o.buttonLabel || o.label);
    paint();
    return { el: h('div', 'st-slide', [lead, input, value]), input, paint, lead };
  }

  window.IslaParts.st = { g, keyed, button, toggle, seg, pill, keycap, field, chip, slider };
})();
