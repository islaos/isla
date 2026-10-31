// Calendar's week (WeekGrid.qml, week-layout.js): Sunday-first days from 07:00 to 23:00 at 40 px an hour, the all-day band, overlap lanes, the now line.
(function () {
  'use strict';

  const { h } = window.Isla;
  const D = window.IslaParts.calDates;

  const H0 = 7;
  const H1 = 23;
  const HH = 40;

  // id -> { lane, lanes } for one day's timed events (clusters of touching events, first free lane).
  function lanes(evs) {
    const out = {};
    let cluster = [];
    let end = 0;
    const flush = () => {
      const free = [];
      for (const e of cluster) {
        let i = free.findIndex((t) => t <= +e.start);
        if (i < 0) i = free.push(0) - 1;
        free[i] = +e.end;
        out[e.id] = { lane: i, lanes: 0 };
      }
      for (const e of cluster) out[e.id].lanes = free.length;
      cluster = [];
    };
    for (const e of evs.slice().sort((a, b) => a.start - b.start || b.end - a.end)) {
      if (cluster.length && +e.start >= end) {
        flush();
        end = 0;
      }
      cluster.push(e);
      end = Math.max(end, +e.end);
    }
    flush();
    return out;
  }

  // WeekBlock.qml: the calendar colour at 28% over the sheet with a 3 px bar; invite outlined, focus striped, past faded.
  function block(v, ev, pos, day, now) {
    const s = Math.max(H0 * 60, D.minutesOf(ev.start));
    const en = Math.min(H1 * 60, D.sameDay(ev.end, day) ? D.minutesOf(ev.end) : H1 * 60);
    if (en <= H0 * 60 || s >= H1 * 60) return null;
    const height = Math.max(18, ((en - s) / 60) * HH - 2);
    const cls = ['cw-block', ev.invite && 'is-invite', ev.focus && 'is-focus', ev.end <= now && 'is-past', v.state.selectedId === ev.id && 'is-selected', height < 30 && 'is-tiny', pos.lanes > 1 && 'is-split'];
    const b = h('button', cls.filter(Boolean).join(' '), [h('b', null, pos.lanes > 1 ? D.short(ev.title) : ev.title), height >= 46 && pos.lanes < 2 ? h('span', null, D.hm(ev.start)) : null]);
    b.type = 'button';
    b.setAttribute('aria-label', ev.title + ', ' + D.span(ev));
    b.style.cssText = `--tone:${ev.color};top:${((s - H0 * 60) / 60) * HH}px;height:${height}px;left:calc(${(pos.lane / pos.lanes) * 100}% + 2px);width:calc(${100 / pos.lanes}% - 4px)`;
    b.addEventListener('click', () => v.select(ev.id));
    return b;
  }

  function column(v, day, now) {
    const evs = v.store.eventsOn(day).filter((x) => !x.allDay && D.sameDay(x.start, day));
    const pos = lanes(evs);
    const col = h('div', 'cw-col' + (D.sameDay(day, now) ? ' is-today' : ''), evs.map((e) => block(v, e, pos[e.id], day, now)));
    const m = D.minutesOf(now);
    if (D.sameDay(day, now) && m >= H0 * 60 && m <= H1 * 60) {
      const line = h('i', 'cw-now');
      line.style.top = ((m - H0 * 60) / 60) * HH + 'px';
      col.append(line);
    }
    return col;
  }

  // AllDayBand.qml: the week's all-day events as bars across their days.
  function band(v, days) {
    const seen = {};
    const bars = [];
    days.forEach((d, i) => {
      for (const e of v.store.eventsOn(d).filter((x) => x.allDay)) {
        if (seen[e.id]) continue;
        seen[e.id] = true;
        const span = Math.max(1, Math.round((e.end - Math.max(+e.start, +d)) / D.DAY));
        const b = h('button', 'cw-allday' + (v.state.selectedId === e.id ? ' is-selected' : ''), e.title);
        b.type = 'button';
        b.style.cssText = `--tone:${e.color};grid-column:${i + 1} / span ${Math.min(span, 7 - i)}`;
        b.addEventListener('click', () => v.select(e.id));
        bars.push(b);
      }
    });
    return h('div', 'cw-band', [h('span', 'cw-band-label', 'all day'), h('div', 'cw-band-grid', bars)]);
  }

  function week(v) {
    const scroller = h('div', 'cw-scroll');
    const el = h('div', 'cw-week');
    let shownWeek = 0;
    function render() {
      const now = new Date();
      const days = D.weekOf(v.state.day);
      const head = h('div', 'cw-head', [h('span')].concat(days.map((d) => h('span', 'cw-day' + (D.sameDay(d, now) ? ' is-today' : d < D.dayStart(now) ? ' is-past' : ''), [
        h('span', null, D.dayName(d.getDay())), h('b', null, String(d.getDate())),
      ]))));
      const hours = [];
      for (let i = 1; i < H1 - H0; i++) hours.push(h('span', 'cw-hour', D.hourLabel(H0 + i)));
      const grid = h('div', 'cw-grid', [h('div', 'cw-gutter', hours), h('div', 'cw-cols', days.map((d) => column(v, d, now)))]);
      grid.style.height = (H1 - H0) * HH + 'px';
      scroller.replaceChildren(grid);
      el.replaceChildren(head, band(v, days), scroller);
      // A fresh week opens with the selection (or now) 4.5 hours below the top.
      if (+days[0] !== shownWeek) {
        shownWeek = +days[0];
        const sel = v.store.find(v.state.selectedId);
        const ref = sel && !sel.allDay ? sel.start : now;
        requestAnimationFrame(() => { scroller.scrollTop = Math.max(0, ((D.minutesOf(ref) - H0 * 60) / 60 - 4.5) * HH); });
      }
    }
    return { el, render };
  }

  window.IslaParts.calWeek = week;
})();
