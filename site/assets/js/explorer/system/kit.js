// The parts the desk's system cards are built from (ControlPage.qml's head, groups, rows, switches, sliders, fields and buttons), each live.
(function () {
  'use strict';

  const { Views, h, glyph, rv } = window.Isla;
  const X = window.IslaExplorer;

  const g = (n, c) => (n ? glyph(n, c) : h('span', c));
  const two = (t, s) => h('div', 'i-cc-heading', [h('b', null, t), s ? h('span', null, s) : null]);
  const press = (el, run) => {
    if (!run) return el;
    el.addEventListener('click', (e) => {
      e.stopPropagation();
      run(e);
    });
    return el;
  };
  const button = (cls, children, run, label) => {
    const b = press(h('button', cls, children), run);
    b.type = 'button';
    if (label) b.setAttribute('aria-label', label);
    return b;
  };

  const K = {
    // The page head: a badge (or Back to the Control center), title, line.
    head(icon, title, sub, back) {
      const badge = back ? button('i-cc-badge xs-back', g('chevron_left'), back, 'Back') : h('span', 'i-cc-badge', g(icon));
      return h('div', 'i-cc-head', [badge, two(title, sub)]);
    },
    group: (...kids) => h('div', 'i-cc-group', kids.flat().filter(Boolean)),
    label: (text, end) => h('div', 'xs-label', [text, end || null]),
    // A row: glyph, title, line, and a switch (`on` true or false), text or a
    // button at the end; `run` makes the whole row a button.
    row(o) {
      const sw = o.on === undefined ? null : h('i', 'xs-sw' + (o.on ? ' on' : ''));
      const end = o.end ? (o.end instanceof Node ? o.end : h('span', 'xs-end', o.end)) : null;
      const kids = [g(o.icon), two(o.title, o.sub), sw || end];
      const el = o.run ? button('xs-row' + (o.cls ? ' ' + o.cls : ''), kids, o.run) : h('div', 'xs-row' + (o.cls ? ' ' + o.cls : ''), kids);
      if (sw && o.run) el.setAttribute('aria-pressed', String(!!o.on));
      return el;
    },
    // A slider row; `onChange(value)` when it is let go.
    slider(icon, label, value, onChange, end) {
      const input = h('input', 'i-cc-range');
      Object.assign(input, { type: 'range', min: 0, max: 100, value });
      input.setAttribute('aria-label', label);
      const out = h('span', 'xs-end', end || value + '%');
      const paint = () => {
        input.style.setProperty('--v', input.value + '%');
        if (!end) out.textContent = input.value + '%';
      };
      input.addEventListener('input', paint);
      input.addEventListener('change', () => onChange && onChange(+input.value));
      paint();
      return h('div', 'i-cc-slide', [g(icon, 'i-cc-slide-glyph'), input, out]);
    },
    // Big choice buttons (the power modes, the session actions).
    big: (items) => h('div', 'xs-big', items.map((it) => button('xs-bb' + (it.on ? ' on' : ''), [g(it.icon), it.label], it.run))),
    p: (text, cls, icon) => h('p', 'xs-p' + (cls ? ' ' + cls : ''), [icon ? g(icon) : null, text]),
    toast: (text) => h('div', 'xs-toast', text),
    buttons: (items) => h('div', 'xs-btns', items.map((it) => button('i-cc-chip ' + (it.cls || ''), it.label, it.run))),
    // A text field; Enter runs `onEnter(value)`.
    field(placeholder, onEnter, password) {
      const input = h('input', 'xs-input');
      Object.assign(input, { type: password ? 'password' : 'text', placeholder, autocomplete: 'off' });
      input.setAttribute('aria-label', placeholder);
      input.addEventListener('keydown', (e) => {
        if (e.key !== 'Enter') return;
        e.preventDefault();
        onEnter(input.value);
      });
      const el = h('label', 'xs-field on', [password ? g('lock') : null, input, button('xs-go', g('chevron_right'), () => onEnter(input.value), 'Go')]);
      el.input = input;
      return el;
    },
  };

  // A card in the pill: `kids` in the Control center's column, 420 wide.
  Views.ex_card = (d) => {
    const el = h('div', 'i-view-inner ' + (d.cls || ''), rv(h('div', 'i-cc', d.kids.filter(Boolean)), 40, '0.96'));
    return { el, w: d.w || 420, h: d.h, pad: d.pad, radius: d.r || 34 };
  };

  // Draws card `name` in the surface's island; `focus` puts the keyboard
  // in its first field.
  K.show = (ctx, name, kids, more) => {
    const v = X.grow(ctx, name, Object.assign({ view: 'ex_card', kids }, more));
    const field = v.el.querySelector('input:not([type=range])');
    if (field && !ctx.phone) field.focus({ preventScroll: true });
    return v;
  };
  X.kit = K;
})();
