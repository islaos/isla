// Calendar's quick add (QuickAdd.qml): a sentence parsed live into chips, the conflict line, the day it lands on, More options and Save (Enter).
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;
  const Q = window.IslaParts.calParse;

  // PaneHead.qml: the glyph, the title, Close.
  const paneHead = (title, g, onClose) => h('div', 'cq-head', [glyph(g, 'cq-head-glyph'), h('b', null, title), K.circle({ glyph: 'close', label: 'Close (Esc)', size: 28, glyphSize: 15, dim: true, onClick: onClose })]);

  // Chip.qml: 26 high, a glyph or a colour dot, dashed while missing.
  function chip(opts) {
    const b = h(opts.onClick ? 'button' : 'span', ['cq-chip', opts.dashed && 'is-dashed', opts.tint && 'is-tint'].filter(Boolean).join(' '), [
      opts.glyph ? glyph(opts.glyph) : null,
      opts.dot ? h('i', 'cq-dot') : null,
      h('span', null, opts.text),
      opts.tag ? h('span', 'cq-tag', opts.tag) : null,
    ]);
    if (opts.dot) b.style.setProperty('--tone', opts.dot);
    if (opts.onClick) {
      b.type = 'button';
      b.addEventListener('click', (e) => { e.stopPropagation(); opts.onClick(b); });
    }
    return b;
  }

  // DayPreview.qml: the day the event lands on, its events and the new one in its colour.
  function dayPreview(v, range, title, color) {
    if (!range) return h('div', 'cq-preview is-empty', 'The day shows here once it has a day and a time.');
    const evs = v.store.eventsOn(range.start).filter((e) => !e.allDay).slice(0, 4);
    const rows = evs.map((e) => h('span', 'cq-prow', [h('span', 'cq-ptime', D.hm(e.start)), h('i', 'cq-pbar'), h('span', null, e.title)]));
    const mine = h('span', 'cq-prow is-new', [h('span', 'cq-ptime', range.allDay ? 'all day' : D.hm(range.start)), h('i', 'cq-pbar'), h('b', null, title || 'New event')]);
    mine.style.setProperty('--tone', color);
    const all = rows.concat(mine).sort((a, b) => a.firstChild.textContent.localeCompare(b.firstChild.textContent));
    return h('div', 'cq-preview', [h('b', 'cq-pday', D.dayLabel(range.start, new Date())), ...all]);
  }

  // ConflictBox.qml: green "Free at this time", red "Overlaps Standup (Work)", or a quiet hint.
  function conflictLine(box, store, r) {
    const c = r && !r.allDay ? store.conflict(r.start, r.end) : null;
    const kind = c ? (c.hit ? 'warn' : 'ok') : 'idle';
    const text = c ? c.text : r ? 'All day, takes no time' : 'Say a day and a time to check conflicts';
    const icon = { ok: 'check_circle', warn: 'calendar_alert', idle: 'clock_outline' }[kind];
    box.className = 'cq-conflict is-' + kind;
    box.replaceChildren(glyph(icon), h('span', null, text), c ? h('span', 'cq-side', D.hm(r.start) + ' to ' + D.hm(r.end)) : null);
  }

  function quick(v) {
    const input = h('textarea', 'cq-input');
    input.rows = 2;
    input.placeholder = 'Coffee with Joana Friday 9:30 for 30 min #personal with meet';
    input.setAttribute('aria-label', 'New event, write it as you would say it');
    const title = h('div', 'cq-title');
    const chips = h('div', 'cq-chips');
    const conflict = h('div', 'cq-conflict');
    const preview = h('div', 'cq-preview-slot');
    const menu = h('div', 'cq-menu');
    menu.hidden = true;
    const save = K.pill({ accent: true, text: 'Save', key: 'Enter', onClick: () => submit() });
    const el = h('div', 'cq-pane', [
      paneHead('New event', 'calendar_plus', () => v.closePane()),
      input, title, chips, conflict, preview,
      h('p', 'cq-hint', ['A day, a time, "for 30 min" and ', h('b', null, '#calendar'), ' become fields; "with meet" adds a video call. The rest is the title.']),
      h('div', 'cq-foot', [K.pill({ ghost: true, glyph: 'tune', text: 'More options', onClick: () => v.compose('form', draft()) }), save]),
      menu,
    ]);
    let picked = null;
    let meet = null;

    const parsed = () => Q.parse(input.value, new Date(), v.store.CALENDARS);
    function calendarOf(p) {
      return picked || p.calendar || v.store.CALENDARS[0];
    }
    function draft() {
      const p = parsed();
      const r = Q.range(p);
      const cal = calendarOf(p);
      return { title: p.title, start: r && r.start, end: r && r.end, allDay: p.allDay, day: p.day, calendarId: cal.id, meet: meet === null ? p.meet : meet };
    }
    function openMenu() {
      menu.replaceChildren(...v.store.CALENDARS.map((c) => {
        const b = h('button', 'cq-mrow', [h('i', 'cq-dot'), h('span', null, v.store.calLabel(c)), c === calendarOf(parsed()) ? glyph('check') : null]);
        b.type = 'button';
        b.style.setProperty('--tone', c.color);
        b.addEventListener('click', () => { picked = c; menu.hidden = true; draw(); input.focus(); });
        return b;
      }));
      menu.hidden = !menu.hidden;
    }
    function draw() {
      const p = parsed();
      const r = Q.range(p);
      const cal = calendarOf(p);
      const withMeet = meet === null ? p.meet : meet;
      title.textContent = p.title || 'No title yet';
      title.classList.toggle('is-empty', !p.title);
      const today = new Date();
      const label = p.day && D.dayLabel(p.day, today);
      const dayText = !p.day ? 'day' : label !== D.dateLong(p.day) ? label + ', ' + D.dateShort(p.day) : label;
      const time = p.allDay ? 'All day' : p.start ? D.hm(new Date(2000, 0, 1, p.start[0], p.start[1])) + ' · ' + D.dur(p.min) : 'time';
      chips.replaceChildren(
        chip({ glyph: 'calendar_blank', text: dayText, dashed: !p.day, onClick: p.day ? null : () => input.focus() }),
        chip({ glyph: 'clock_outline', text: time, dashed: !p.allDay && !p.start, onClick: p.allDay || p.start ? null : () => input.focus() }),
        chip({ dot: cal.color, text: v.store.calLabel(cal), tag: !picked && !p.calendar ? 'default' : '', onClick: openMenu }),
        chip({ glyph: 'video_outline', text: 'Google Meet', tint: withMeet, dashed: !withMeet, onClick: () => { meet = !withMeet; draw(); } })
      );
      conflictLine(conflict, v.store, r);
      preview.replaceChildren(dayPreview(v, r, p.title, cal.color));
      save.classList.toggle('is-off', !r);
    }
    // Save, or a shake when the day or the time is missing.
    function submit() {
      const d = draft();
      if (!d.start) {
        el.classList.remove('is-shake');
        void el.offsetWidth;
        el.classList.add('is-shake');
        input.focus();
        return;
      }
      v.create(d);
    }
    input.addEventListener('input', draw);
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && !e.shiftKey) {
        e.preventDefault();
        submit();
      }
    });
    function open() {
      input.value = '';
      picked = null;
      meet = null;
      menu.hidden = true;
      draw();
      requestAnimationFrame(() => input.focus({ preventScroll: true }));
    }
    return { el, open };
  }

  window.IslaParts.calQuick = quick;
})();
