// Calendar's event form (EventForm.qml, FormBody.qml): the title, All day, Start and End, the calendar, Google Meet, the place and the notes; Cancel and Save.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  const pad = (n) => String(n).padStart(2, '0');
  const ymd = (d) => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  function fromInputs(date, time) {
    const [y, m, d] = date.split('-').map(Number);
    const [hh, mm] = (time || '00:00').split(':').map(Number);
    return new Date(y, m - 1, d, hh, mm);
  }

  // FormRow.qml: a glyph, then the row's controls.
  const row = (g, children, cls) => h('div', 'cf-row' + (cls ? ' ' + cls : ''), [glyph(g, 'cf-glyph'), h('div', 'cf-ctl', children)]);

  function input(type, label, cls) {
    const i = h('input', 'cf-input' + (cls ? ' ' + cls : ''));
    i.type = type;
    i.setAttribute('aria-label', label);
    return i;
  }
  // Switch.qml: a 36 x 20 track.
  function toggle(label) {
    const b = h('button', 'cf-switch', h('i'));
    b.type = 'button';
    b.setAttribute('role', 'switch');
    b.setAttribute('aria-label', label);
    b.addEventListener('click', () => b.setAttribute('aria-checked', String(b.getAttribute('aria-checked') !== 'true')));
    return b;
  }
  const on = (sw) => sw.getAttribute('aria-checked') === 'true';

  function form(v) {
    const f = {
      title: h('input', 'cf-title'), allDay: toggle('All day'), date: input('date', 'Start date'), start: input('time', 'Start'),
      endDate: input('date', 'End date'), end: input('time', 'End'), meet: toggle('Add Google Meet'),
      location: input('text', 'Add location'), notes: h('textarea', 'cf-notes'), cal: h('select', 'cf-cal'),
    };
    f.title.placeholder = 'Add title';
    f.title.setAttribute('aria-label', 'Add title');
    f.location.placeholder = 'Add location';
    f.notes.placeholder = 'Add description';
    f.notes.setAttribute('aria-label', 'Add description');
    f.notes.rows = 3;
    f.cal.setAttribute('aria-label', 'Account and calendar');
    for (const c of v.store.CALENDARS) f.cal.append(new Option(v.store.calLabel(c), c.id));
    const head = h('div', 'cq-head', [glyph('calendar_plus', 'cq-head-glyph'), h('b', null, 'New event'), K.circle({ glyph: 'close', label: 'Close (Esc)', size: 28, glyphSize: 15, dim: true, onClick: () => v.closePane() })]);
    const error = h('p', 'cf-error');
    const el = h('div', 'cf-pane', [
      head,
      h('div', 'cf-body', [
        f.title,
        row('clock_outline', [h('span', 'cf-when', [f.date, f.start, h('span', 'cf-to', 'to'), f.endDate, f.end]), h('label', 'cf-line', [f.allDay, 'All day'])]),
        row('calendar_blank', [f.cal], 'is-cal'),
        row('video_outline', [h('label', 'cf-line', [f.meet, 'Add Google Meet'])]),
        row('map_marker_outline', [f.location]),
        row('text_long', [f.notes]),
      ]),
      h('div', 'cf-foot', [error, h('div', 'cq-foot', [K.pill({ ghost: true, text: 'Cancel', onClick: () => v.closePane() }), K.pill({ accent: true, text: 'Save', key: 'Ctrl ↵', onClick: () => save() })])]),
    ]);
    let editing = null;
    f.allDay.addEventListener('click', () => el.classList.toggle('is-allday', on(f.allDay)));
    el.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) {
        e.preventDefault();
        save();
      }
    });

    function save() {
      const allDay = on(f.allDay);
      const start = fromInputs(f.date.value, allDay ? '00:00' : f.start.value);
      let end = allDay ? D.addDays(fromInputs(f.endDate.value, '00:00'), 1) : fromInputs(f.endDate.value, f.end.value);
      if (isNaN(start) || isNaN(end)) return (error.textContent = 'Pick a start and an end.');
      if (end <= start) return (error.textContent = 'The end comes before the start. Move it later.');
      const draft = { title: f.title.value.trim() || 'New event', start, end, allDay, calendarId: f.cal.value, meet: on(f.meet), location: f.location.value.trim(), description: f.notes.value.trim() };
      if (editing) v.update(editing, draft);
      else v.create(draft);
    }

    // `d`: a quick add's draft ({ title, start, end, allDay, day, calendarId, meet }) or { id } to edit.
    function open(d) {
      const ev = d && d.id ? v.store.find(d.id) : null;
      editing = ev ? ev.id : null;
      head.children[1].textContent = ev ? 'Edit event' : 'New event';
      const base = ev || d || {};
      const start = base.start || (() => { const s = new Date(base.day || v.state.day); s.setHours(new Date().getHours() + 1, 0, 0, 0); return s; })();
      const end = base.end || new Date(start.getTime() + 60 * D.MIN);
      f.title.value = base.title || '';
      f.allDay.setAttribute('aria-checked', String(!!base.allDay));
      el.classList.toggle('is-allday', !!base.allDay);
      f.date.value = ymd(start);
      f.start.value = pad(start.getHours()) + ':' + pad(start.getMinutes());
      f.endDate.value = ymd(base.allDay ? new Date(end - D.DAY) : end);
      f.end.value = pad(end.getHours()) + ':' + pad(end.getMinutes());
      f.cal.value = base.calendarId || v.store.CALENDARS[0].id;
      f.meet.setAttribute('aria-checked', String(!!(ev ? ev.meetUrl : base.meet)));
      f.location.value = base.location || '';
      f.notes.value = base.description || '';
      error.textContent = '';
      requestAnimationFrame(() => f.title.focus({ preventScroll: true }));
    }
    return { el, open };
  }

  window.IslaParts.calForm = form;
})();
