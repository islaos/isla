// The themes demo's controls: labelled radio groups (segments, theme and palette chips) with arrow-key moves.
(function () {
  'use strict';

  const { h } = window.Isla;
  const { themeSwatch } = window.IslaParts;
  let ids = 0;

  const ARROWS = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 };

  // One radio: a click picks it, an arrow key calls `move(dir)`.
  function radioButton(o, onPick, move) {
    const b = h('button', null, [o.swatch ? themeSwatch(o.swatch) : null, o.label]);
    b.type = 'button';
    b.setAttribute('role', 'radio');
    b.addEventListener('click', () => onPick(o.value));
    b.addEventListener('keydown', (e) => {
      if (!ARROWS[e.key]) return;
      e.preventDefault();
      move(ARROWS[e.key]);
    });
    return b;
  }

  // A labelled radio group: `options` are [{ value, label, swatch? }].
  // `onPick(value)` runs on a click or an arrow key; `set(value)` and
  // `setOptions(options, value)` redraw it. `kind` styles it: 'seg' or
  // 'chips'; `hint` is a line under it (`hint` on the result).
  function radios(labelText, kind, onPick, hint) {
    const labelId = 'th-label-' + ++ids;
    const group = h('div', 'th-' + kind);
    group.setAttribute('role', 'radiogroup');
    group.setAttribute('aria-labelledby', labelId);
    const label = h('span', 'th-label', labelText);
    label.id = labelId;
    const hintEl = hint ? h('span', 'th-hint', hint) : null;
    if (hintEl) {
      hintEl.id = labelId + '-hint';
      group.setAttribute('aria-describedby', hintEl.id);
    }
    const el = h('div', 'th-field', [label, group, hintEl]);
    let buttons = [];
    let values = [];

    function set(value, focus) {
      buttons.forEach((b, i) => {
        const on = values[i] === value;
        b.setAttribute('aria-checked', on ? 'true' : 'false');
        b.tabIndex = on ? 0 : -1;
        if (on && focus) b.focus();
      });
    }

    function move(i, dir) {
      const j = (i + dir + buttons.length) % buttons.length;
      onPick(values[j]);
      set(values[j], true);
    }

    function setOptions(options, value) {
      const focused = buttons.indexOf(document.activeElement) >= 0;
      values = options.map((o) => o.value);
      buttons = options.map((o, i) => radioButton(o, onPick, (dir) => move(i, dir)));
      group.replaceChildren(...buttons);
      set(value, focused);
    }

    return { el, hint: hintEl, set, setOptions };
  }

  window.IslaSite.themeControls = { radios };
})();
