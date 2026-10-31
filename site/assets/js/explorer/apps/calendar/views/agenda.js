// Calendar's agenda (AgendaList.qml, EventRow.qml, RowMeta.qml): the day in view and the next 28 days with events, the now line, rows that select into the pane.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  // RowMeta.qml: now, invite, Meet or the place or Focus, the room, else the length.
  function meta(ev, now) {
    const bits = [];
    if (now >= ev.start && now < ev.end) bits.push(h('b', 'is-accent', 'now'));
    if (ev.invite) bits.push(h('span', 'is-accent', 'invite'));
    if (ev.meetUrl) bits.push(h('span', null, [glyph('video_outline'), 'Meet']));
    else if (ev.location) bits.push(h('span', null, [glyph('map_marker_outline'), ev.location.split(',')[0]]));
    else if (ev.focus) bits.push(h('span', null, [glyph('target'), 'Focus']));
    if (ev.room) bits.push(h('span', 'is-faint', '·'), h('span', null, ev.room.split(',')[0]));
    if (!bits.length) bits.push(h('span', null, D.dur(D.lengthMin(ev))));
    return h('span', 'ca-meta', bits);
  }

  // The row's time column: "all day", or the start and the length.
  function timeOf(ev) {
    if (ev.allDay) return [h('span', 'ca-time is-allday', 'all day')];
    return [h('b', 'ca-time', D.hm(ev.start)), h('span', 'ca-len', D.dur(D.lengthMin(ev)))];
  }
  // Search rows lead with the date: "Sat 31" over "Oct".
  const dateOf = (ev) => h('span', 'ca-date', [h('b', null, D.dayName(ev.start.getDay()) + ' ' + ev.start.getDate()), h('span', null, D.monthName(ev.start.getMonth(), true))]);
  // Join from 10 minutes before a meeting until it ends, pulsing until it starts.
  function joinOf(v, ev, now) {
    if (ev.allDay || !ev.meetUrl || now >= ev.end || ev.start - now > 10 * D.MIN) return null;
    return K.pill({ small: true, accent: true, glyph: 'video', text: 'Join', cls: ev.start > now ? 'is-pulse' : '', onClick: () => v.join(ev.id) });
  }
  function rowClass(v, ev, now, search) {
    const past = !search && !ev.allDay && ev.end <= now;
    const cls = ['ca-row', ev.allDay && 'is-allday', ev.invite && 'is-invite', past && 'is-past', v.state.selectedId === ev.id && 'is-selected'];
    return cls.filter(Boolean).join(' ');
  }

  // EventRow.qml: time and length, the colour bar, title and meta, the account mark, Join close to a meeting.
  function eventRow(v, ev, now, opts) {
    const search = !!(opts && opts.search);
    const bar = h('i', 'ca-bar');
    bar.style.setProperty('--tone', ev.color);
    const title = h('b', 'ca-title' + (ev.response === 'declined' ? ' is-declined' : ''), ev.title);
    const row = h('div', rowClass(v, ev, now, search), [
      search ? dateOf(ev) : null, h('span', 'ca-when', timeOf(ev)), bar,
      h('span', 'ca-text', [title, ev.allDay ? null : meta(ev, now)]),
      h('span', 'ca-trail', [glyph(ev.accountGlyph, 'ca-mark'), joinOf(v, ev, now)]),
    ]);
    row.setAttribute('role', 'button');
    row.tabIndex = 0;
    row.dataset.id = ev.id;
    row.setAttribute('aria-label', ev.title + ', ' + D.span(ev));
    row.addEventListener('click', () => v.select(ev.id));
    row.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); v.select(ev.id); } });
    return row;
  }

  // DayHeader.qml: "Today · Tuesday, October 6", today's bold part in the accent.
  function dayHeader(day, now) {
    const hd = D.dayHead(day, now);
    return h('div', 'ca-head' + (D.sameDay(day, now) ? ' is-today' : ''), [h('b', null, hd.bold), hd.rest ? ' ' + hd.rest : '']);
  }

  // agenda-items.js: per day its header, rows, the now line, the empty line.
  function agendaDay(v, d, now, evs, i) {
    const out = [dayHeader(d, now)];
    const today = D.sameDay(d, now);
    let placed = !today;
    for (const e of evs) {
      if (!placed && !e.allDay && e.start > now) {
        out.push(h('i', 'ca-now'));
        placed = true;
      }
      out.push(eventRow(v, e, now));
    }
    if (!placed && evs.some((e) => !e.allDay)) out.push(h('i', 'ca-now'));
    if (!evs.length) out.push(h('p', 'ca-none', today ? 'Nothing scheduled today' : 'Nothing scheduled'));
    return h('section', 'ca-day' + (i === 0 ? ' is-first' : ''), out);
  }

  function agenda(v) {
    const el = h('div', 'ca-list');
    function render() {
      const now = new Date();
      const days = [];
      for (let i = 0; i < 28; i++) {
        const d = D.addDays(v.state.day, i);
        const evs = v.store.eventsOn(d).filter((x) => x.allDay || D.sameDay(x.start, d));
        if (evs.length || i === 0) days.push(agendaDay(v, d, now, evs, i));
      }
      const end = h('p', 'ca-end', ['Further ahead:', K.keycap('G'), 'to go to a date']);
      el.replaceChildren(...days, end);
    }
    return { el, render };
  }

  // SearchList.qml: upcoming matches, then past ones, each row with its date.
  function searchList(v) {
    const el = h('div', 'ca-list ca-search');
    function render() {
      const now = new Date();
      const hits = v.results();
      if (!v.state.search.trim()) return el.replaceChildren(K.empty({ glyph: 'magnify', title: 'Search your events', text: 'Titles, places, notes and guests, in every calendar.' }));
      if (!hits.length) return el.replaceChildren(K.empty({ glyph: 'magnify', title: 'Nothing found', text: 'Try another word.' }));
      const up = hits.filter((e) => e.end > now);
      const past = hits.filter((e) => e.end <= now).reverse();
      const group = (title, list) => (list.length ? [h('div', 'ca-head', h('b', null, title))].concat(list.map((e) => eventRow(v, e, now, { search: true }))) : []);
      el.replaceChildren(...group('Upcoming', up), ...group('Past', past));
    }
    return { el, render };
  }

  window.IslaParts.calAgenda = { agenda, searchList };
})();
