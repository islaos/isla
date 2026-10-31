// The Settings app's rows and groups: the raised group, captions, hints, list and switch rows, pick lists, the big buttons and Island settings' cards.
(function () {
  'use strict';

  const { h, rv } = window.Isla;
  const st = window.IslaParts.st;
  const { g, button } = st;

  // control/parts/Group.qml: rows on a raised card, radius 22, padding 8.
  function group(children, cls) {
    return h('section', 'st-group' + (cls ? ' ' + cls : ''), children);
  }

  // control/parts/Caption.qml: "Output", "Known networks".
  function caption(text, trail) {
    return h('div', 'st-caption', [h('span', null, text), trail || null]);
  }

  // apps/settings/parts/Hint.qml: a 12 px dim line that wraps.
  function hint(text, tone) {
    return h('p', 'st-hint' + (tone ? ' is-' + tone : ''), text);
  }

  function texts(o) {
    const sub = o.sub ? h('span', 'st-row-sub' + (o.subTone ? ' is-' + o.subTone : ''), o.sub) : null;
    return h('span', 'st-row-text', [h('b', 'st-row-title', o.title), sub]);
  }

  function lead(o) {
    if (o.icon) return h('span', 'st-row-glyph', window.Isla.appIcon(o.icon, 24));
    return o.glyph ? g(o.glyph, 'st-row-glyph' + (o.tone ? ' is-' + o.tone : '')) : null;
  }

  // control/parts/ListRow.qml and display/InfoRow.qml: the glyph slot, a
  // bold title over a dim line and what sits at its end. With `onClick` it
  // is a button that lights; without, it only informs. `end` holds the
  // row's own controls; `trail` a mark and `trailText` a dim word.
  function row(o) {
    const end = h('span', 'st-row-end', [
      o.trailText ? h('span', 'st-row-trailtext', o.trailText) : null,
      o.trail ? g(o.trail, 'st-row-trail') : null,
    ].concat(o.end || []));
    const parts = [lead(o), texts(o), end];
    const el = o.onClick ? button('st-row is-button', parts, o.onClick, o.key) : h('div', 'st-row', parts);
    if (o.compact) el.classList.add('is-compact');
    if (o.selected) el.classList.add('is-selected');
    if (o.onClick && o.expanded !== undefined) el.setAttribute('aria-expanded', String(o.expanded));
    if (o.label) el.setAttribute('aria-label', o.label);
    return el;
  }

  // control/parts/SwitchRow.qml: only the switch takes the pointer. `sub`
  // may be a function of the state; `onTone` lights the glyph while on.
  function switchRow(o) {
    const subOf = (on) => (typeof o.sub === 'function' ? o.sub(on) : o.sub);
    const el = row({ glyph: o.glyph, tone: o.on && o.onTone ? o.onTone : null, title: o.title, sub: subOf(o.on) });
    const sw = st.toggle(o.title, o.on, (on) => {
      const sub = el.querySelector('.st-row-sub');
      if (sub) sub.textContent = subOf(on);
      const glyph = el.querySelector('.st-row-glyph');
      if (o.onTone) glyph.classList.toggle('is-' + o.onTone, on);
      o.onChange(on);
    }, o.key);
    el.querySelector('.st-row-end').append(sw.el);
    if (o.off) {
      el.classList.add('is-off');
      sw.el.disabled = true;
    }
    return el;
  }

  // The Output group's pick list: a fill list under its row, the check on
  // the current entry. `items` are [{ id, title, sub, glyph, trailText }].
  function pick(items, current, onPick, key) {
    const list = h('div', 'st-pick');
    list.setAttribute('role', 'listbox');
    items.forEach((it, i) => {
      const on = it.id === current;
      const r = row({ glyph: it.glyph, title: it.title, sub: it.sub, compact: true, trailText: it.trailText, trail: on ? 'check' : null, key: key && key + i, onClick: () => onPick(it) });
      r.setAttribute('role', 'option');
      r.setAttribute('aria-selected', String(on));
      if (on) r.querySelector('.st-row-trail').classList.add('is-accent');
      list.append(r);
    });
    return list;
  }

  // control/power/BigButton.qml: an 80 px tile with its glyph over its name
  // (and a key under it), on the accent while it is the selected mode.
  function big(o) {
    const b = button('st-big' + (o.selected ? ' is-selected' : '') + (o.compact ? ' is-compact' : ''), [
      g(o.glyph, o.tone ? 'is-' + o.tone : ''),
      h('b', null, o.title),
      o.keys ? h('span', 'st-big-key', o.keys) : null,
    ], o.onClick, o.key);
    if (o.selected !== undefined) b.setAttribute('aria-pressed', String(!!o.selected));
    return b;
  }

  // settings/SettingRow.qml: a bold title and a dim line, the control at the
  // right or, `stacked`, under the text; `indent` is a sub-option.
  function setRow(o) {
    const text = h('span', 'st-set-text', [h('b', null, o.title), o.sub ? h('span', null, o.sub) : null]);
    const el = h('div', 'st-set-row' + (o.stacked ? ' is-stacked' : '') + (o.indent ? ' is-indent' : ''), [text, o.control]);
    if (o.off) el.classList.add('is-off');
    return el;
  }

  // settings/SettingsCard.qml: Island settings' groups, radius 22, padding 6.
  function card(rows) {
    return h('section', 'st-card', rows);
  }

  // A page: its groups, revealed 80 ms after it shows and 40 ms apart.
  function page(groups) {
    const el = h('div', 'st-page');
    groups.filter(Boolean).forEach((node, i) => el.append(rv(node, 80 + i * 40, '0.97')));
    return el;
  }

  Object.assign(st, { group, caption, hint, row, switchRow, pick, big, setRow, card, page });
})();
