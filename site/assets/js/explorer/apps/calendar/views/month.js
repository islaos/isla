// Calendar's month (MonthGrid.qml, MonthCell.qml, MonthItem.qml) and the date chip's jump popover (JumpPopover.qml's mini month).
(function () {
  'use strict';

  const { h } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  // MonthItem.qml: an all-day tinted bar, or a dot, HH:MM and the title.
  function item(v, ev, now) {
    const past = !ev.allDay && ev.end <= now;
    const b = h('button', ['cm-item', ev.allDay && 'is-allday', ev.invite && 'is-invite', past && 'is-past', v.state.selectedId === ev.id && 'is-selected'].filter(Boolean).join(' '), [
      ev.allDay ? null : h('i', 'cm-dot'),
      ev.allDay ? null : h('span', 'cm-time', D.hm(ev.start)),
      h('span', 'cm-title', ev.title),
    ]);
    b.type = 'button';
    b.style.setProperty('--tone', ev.color);
    b.setAttribute('aria-label', ev.title + ', ' + D.span(ev));
    b.addEventListener('click', (e) => { e.stopPropagation(); v.select(ev.id); });
    return b;
  }

  // MonthCell.qml: the number chip (today in the accent), up to 3 items, then "+N"; a click opens the agenda there.
  function cell(v, day, now) {
    const evs = v.store.eventsOn(day).filter((x) => x.allDay || D.sameDay(x.start, day));
    const outside = day.getMonth() !== v.state.day.getMonth();
    const cls = ['cm-cell', outside && 'is-outside', D.sameDay(day, now) && 'is-today', day < D.dayStart(now) && 'is-past'];
    const more = evs.length > 3 ? h('span', 'cm-more', '+' + (evs.length - 3)) : null;
    const c = h('div', cls.filter(Boolean).join(' '), [h('span', 'cm-num', String(day.getDate()))].concat(evs.slice(0, 3).map((e) => item(v, e, now)), more));
    c.addEventListener('click', () => v.openDay(day));
    return c;
  }

  function month(v) {
    const el = h('div', 'cm-month');
    function render() {
      const now = new Date();
      const names = D.weekOf(now).map((d) => h('span', 'cm-wd', D.dayName(d.getDay())));
      el.replaceChildren(h('div', 'cm-wds', names), h('div', 'cm-grid', D.monthGrid(v.state.day).map((d) => cell(v, d, now))));
    }
    return { el, render };
  }

  // The jump popover: a mini month under the date chip; a day goes there, Esc closes.
  function jump(v) {
    let shown = null;
    const title = h('b', 'cj-title');
    const grid = h('div', 'cj-grid');
    const step = (n) => { shown = D.monthStart(shown, n); draw(); };
    const el = h('div', 'cj-pop', [
      h('div', 'cj-head', [
        title,
        K.circle({ glyph: 'chevron_left', label: 'Previous month', size: 28, glyphSize: 15, quiet: true, onClick: () => step(-1) }),
        K.circle({ glyph: 'chevron_right', label: 'Next month', size: 28, glyphSize: 15, quiet: true, onClick: () => step(1) }),
      ]),
      h('div', 'cj-wds', D.weekOf(new Date()).map((d) => h('span', null, D.dayName(d.getDay())[0]))),
      grid,
    ]);
    el.hidden = true;
    el.setAttribute('role', 'dialog');
    el.setAttribute('aria-label', 'Go to a date');
    el.addEventListener('click', (e) => e.stopPropagation());
    function draw() {
      const now = new Date();
      title.textContent = D.monthTitle(shown);
      grid.replaceChildren(...D.monthGrid(shown).map((d) => {
        const cls = ['cj-day', d.getMonth() !== shown.getMonth() && 'is-outside', D.sameDay(d, now) && 'is-today', D.sameDay(d, v.state.day) && 'is-on'];
        const b = h('button', cls.filter(Boolean).join(' '), String(d.getDate()));
        b.type = 'button';
        b.setAttribute('aria-label', D.dateLong(d, now));
        b.addEventListener('click', () => { close(); v.setDay(d); v.focusKeys(); });
        return b;
      }));
    }
    function open() {
      shown = D.monthStart(v.state.day);
      draw();
      el.hidden = false;
      const on = grid.querySelector('.is-on') || grid.firstChild;
      on.focus({ preventScroll: true });
    }
    function close() {
      if (el.hidden) return false;
      el.hidden = true;
      return true;
    }
    return { el, open, close, toggle: () => (el.hidden ? open() : close()) };
  }

  window.IslaParts.calMonth = { month, jump };
})();
