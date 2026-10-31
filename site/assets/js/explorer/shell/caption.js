// The caption under the desk: what is open (glyph, name, line from the registry), what to try, its real keys as keycaps with the key that stands in here, and its buttons.
(function () {
  'use strict';

  const { h } = window.Isla;
  const { $ } = window.IslaSite;
  const X = window.IslaExplorer;
  const F = window.IslaFeatures;

  const el = {
    glyph: $('#ex-glyph'),
    name: $('#ex-name'),
    line: $('#ex-line'),
    try: $('#ex-try'),
    keys: $('#ex-keys'),
    ctl: $('#ex-ctl'),
  };
  // The idle caption as the page wrote it, put back by rest().
  const copy = (node) => Array.from(node.childNodes, (n) => n.cloneNode(true));
  const idle = { glyph: el.glyph.textContent, name: el.name.textContent, line: el.line.textContent, try: copy(el.try), keys: copy(el.keys) };

  // The real keys of a feature as keycaps (or the words Isla shows), then
  // the keys that do it in this browser when they differ.
  function keys(feature) {
    const caps = feature.keys ? F.keycaps(feature) : [];
    const out = [];
    if (caps.length) out.push(h('span', null, 'In Isla'), ...caps.map((c) => h('kbd', null, c)));
    else if (feature.hint) out.push(h('span', null, 'In Isla'), h('span', 'ex-hint', feature.hint));
    const here = X.keys.here(feature);
    if (here) out.push(h('span', 'ex-here', 'Here ' + here));
    return out;
  }

  // A button; `keep` ones give the keyboard back after the caption redraws.
  let refocus = null;
  function button(c) {
    const b = h('button', 'ex-btn ex-btn-plain', c.label);
    b.type = 'button';
    b.addEventListener('click', () => {
      refocus = c.keep ? c.label : null;
      c.run();
    });
    if (c.keep) b.dataset.keep = '';
    return b;
  }
  function restoreFocus() {
    const same = refocus && Array.from(el.ctl.querySelectorAll('[data-keep]')).find((b) => b.textContent === refocus);
    refocus = null;
    if (same) same.focus({ preventScroll: true });
  }

  X.caption = {
    // `feature`: a registry entry, or { name, line, keys } for what is not.
    show(feature) {
      el.glyph.textContent = F.glyphs[feature.glyph] || el.glyph.textContent;
      el.name.textContent = feature.name;
      el.line.textContent = feature.line || '';
      el.try.textContent = '';
      el.keys.replaceChildren(...keys(feature));
      this.controls([]);
    },
    // A line of what to try: plain text, with **words** in bold.
    say(text) {
      const parts = String(text).split('**');
      el.try.replaceChildren(...parts.map((p, i) => (i % 2 ? h('b', null, p) : p)));
    },
    // The open thing's own buttons.
    controls(list) {
      el.ctl.replaceChildren(...list.map(button));
      if (X.phone) X.phone.controls(el.ctl);
      restoreFocus();
    },
    rest() {
      el.glyph.textContent = idle.glyph;
      el.name.textContent = idle.name;
      el.line.textContent = idle.line;
      el.try.replaceChildren(...idle.try.map((n) => n.cloneNode(true)));
      el.keys.replaceChildren(...idle.keys.map((n) => n.cloneNode(true)));
      refocus = null;
      el.ctl.replaceChildren();
      if (X.phone) X.phone.controls(el.ctl);
    },
  };
  // What the desk's parts say goes to the caption's line.
  X.say = (text) => X.caption.say(text);
})();
