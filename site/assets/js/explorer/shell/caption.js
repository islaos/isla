// The caption under the desk: the feature's glyph, name and line from the registry, what to try, its real keys as keycaps, and the play's controls.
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

  const DEFAULT_TRY = {
    try: 'Try it on the desk.',
    watch: 'A short preview of it on the desk.',
    row: 'No demo for this one yet. Its line and keys are as Isla shows them.',
  };

  // The real keys of a feature as keycaps, or the words Isla shows instead;
  // nothing for a feature with neither, as Isla's own map.
  function keys(feature) {
    const caps = F.keycaps(feature);
    if (caps.length) return [h('span', null, 'In Isla'), ...caps.map((c) => h('kbd', null, c))];
    return feature.hint ? [h('span', null, 'In Isla'), h('span', 'ex-hint', feature.hint)] : [];
  }

  // The next feature of the same area, in the map's order, wrapping around.
  function nextOf(feature) {
    const area = F.all().filter((f) => f.area === feature.area);
    return area[(area.indexOf(feature) + 1) % area.length];
  }

  // A step button (`keep`) that rebuilds the caption takes the keyboard back
  // to the button with its label, or the other step button once it greys out.
  let refocus = null;
  function button(c) {
    const b = h('button', 'ex-btn ex-btn-plain' + (c.info ? ' ex-info' : ''), c.label);
    b.type = 'button';
    if (c.info) b.disabled = true;
    else
      b.addEventListener('click', () => {
        refocus = c.keep ? c.label : null;
        c.run();
      });
    if (c.disabled) b.disabled = true;
    if (c.keep) b.dataset.keep = '';
    return b;
  }
  function restoreFocus() {
    const keep = Array.from(el.ctl.querySelectorAll('[data-keep]'));
    const same = refocus && keep.find((b) => b.textContent === refocus);
    if (!same) return;
    refocus = null;
    const target = same.disabled ? keep.find((b) => !b.disabled) : same;
    if (target) target.focus({ preventScroll: true });
  }

  // The Next button stays after a play's own controls until the next show().
  let nextBtn = null;

  X.caption = {
    show(feature, tier, detail) {
      el.glyph.textContent = F.glyphs[feature.glyph] || '';
      el.name.textContent = feature.name;
      el.line.textContent = feature.line;
      el.try.textContent = DEFAULT_TRY[tier || 'row'];
      el.keys.replaceChildren(...keys(feature));
      const next = nextOf(feature);
      nextBtn = detail && detail.tour ? null : button({ label: 'Next: ' + next.name, run: () => X.play(next.id) });
      this.controls([]);
    },
    // A play's own line: plain text, with **words** in bold.
    say(text) {
      const parts = String(text).split('**');
      el.try.replaceChildren(...parts.map((p, i) => (i % 2 ? h('b', null, p) : p)));
    },
    // The play's own buttons (Replay, Back, Next step, Stop the tour), before Next.
    controls(list) {
      el.ctl.replaceChildren(...list.map(button), ...(nextBtn ? [nextBtn] : []));
      if (X.phone) X.phone.controls(el.ctl);
      restoreFocus();
    },
    rest() {
      el.glyph.textContent = idle.glyph;
      el.name.textContent = idle.name;
      el.line.textContent = idle.line;
      el.try.replaceChildren(...idle.try.map((n) => n.cloneNode(true)));
      el.keys.replaceChildren(...idle.keys.map((n) => n.cloneNode(true)));
      nextBtn = null;
      refocus = null;
      el.ctl.replaceChildren();
      if (X.phone) X.phone.controls(el.ctl);
    },
  };
})();
