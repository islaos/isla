// Calendar's store (CalendarStore.qml): the events by day, the next one, conflicts, and the writes (create, reply, delete with Undo, join).
(function () {
  'use strict';

  const D = window.IslaParts.calDates;
  const S = window.IslaParts.calSamples;
  const events = S.events();
  const listeners = new Set();
  const changed = () => listeners.forEach((fn) => fn());
  let seq = 0;

  const find = (id) => events.find((e) => e.id === id) || null;
  const calendar = (id) => S.CALENDARS.find((c) => c.id === id) || null;
  const account = (id) => S.ACCOUNTS.find((a) => a.id === id) || null;
  const calLabel = (c) => (c.primary ? account(c.accountId).label : account(c.accountId).label + ' · ' + c.name);

  // A day's events: all day ones covering it, then the timed ones by start.
  function eventsOn(day) {
    const a = D.dayStart(day);
    const b = D.addDays(a, 1);
    return events.filter((e) => e.start < b && e.end > a).sort((x, y) => (y.allDay - x.allDay) || x.start - y.start);
  }

  // The next timed event from now (or the one on now), not declined.
  function nextEvent(now) {
    const t = (now || new Date()).getTime();
    return events.filter((e) => !e.allDay && e.end > t && e.response !== 'declined').sort((x, y) => x.start - y.start)[0] || null;
  }

  // targets.js: "Free at this time" or "Overlaps Standup (Work)".
  function conflict(start, end, skipId) {
    const list = events.filter((e) => !e.allDay && e.id !== skipId && e.start < end && e.end > start && e.response !== 'declined');
    if (!list.length) return { hit: false, text: 'Free at this time' };
    const more = list.length > 1 ? ' and ' + (list.length - 1) + ' more' : '';
    return { hit: true, text: 'Overlaps ' + D.short(list[0].title) + ' (' + list[0].accountLabel + ')' + more };
  }

  // CalendarWrites.create: the toast says where it went and what it made.
  function create(draft) {
    const cal = calendar(draft.calendarId) || S.CALENDARS[0];
    const code = draft.meet ? 'new-' + (++seq).toString(36).padStart(3, 'x') + '-isla' : '';
    const e = S.shape({
      id: 'ev-new-' + ++seq, calendarId: cal.id, title: draft.title || 'New event', start: draft.start, end: draft.end,
      allDay: !!draft.allDay, location: draft.location || '', description: draft.description || '',
      meetUrl: code ? 'https://meet.google.com/' + code : '', meetCode: code, reminders: draft.allDay ? [] : [10],
    });
    events.push(e);
    changed();
    return { event: e, text: ['Saved to ' + calLabel(cal)].concat(draft.meet ? ['Meet link created'] : []).join(' · ') };
  }

  // CalendarWrites.update: the fields in place, the calendar's colours when it moves.
  function update(id, draft) {
    const i = events.findIndex((e) => e.id === id);
    if (i < 0) return '';
    const e = events[i];
    const code = draft.meet ? e.meetCode || 'upd-' + (++seq).toString(36).padStart(3, 'x') + '-isla' : '';
    const fields = ['title', 'start', 'end', 'allDay', 'location', 'description'].reduce((o, k) => Object.assign(o, { [k]: draft[k] }), {});
    events[i] = S.shape(Object.assign({}, e, fields, { calendarId: draft.calendarId, meetCode: code, meetUrl: code ? 'https://meet.google.com/' + code : '' }));
    changed();
    return 'Event changed';
  }

  // CalendarWrites.rsvp: my answer, the invite mark off once answered.
  function rsvp(id, response) {
    const e = find(id);
    if (!e) return '';
    e.response = response;
    e.invite = false;
    const me = e.attendees.find((p) => p.self);
    if (me) me.response = response;
    changed();
    return 'Reply sent: ' + D.RSVP_LABEL[response] + ' (' + e.accountLabel + ')';
  }

  function remove(id) {
    const i = events.findIndex((e) => e.id === id);
    if (i < 0) return null;
    const [gone] = events.splice(i, 1);
    changed();
    return { text: 'Event deleted', undo: () => { events.push(gone); changed(); } };
  }

  // CalendarLinks.join: opens the call; here it only says so.
  const join = (id) => {
    const e = find(id);
    return e && e.meetUrl ? 'Opening Meet as ' + e.account : '';
  };

  // A sample's event (deliver), once per id; `make()` builds it at delivery time.
  function arrive(id, make) {
    const had = find(id);
    if (had) return had;
    const e = S.shape(Object.assign({ id }, make()));
    events.push(e);
    changed();
    return e;
  }

  // Search: title, place, description and people (SearchList).
  function search(q) {
    const t = q.trim().toLowerCase();
    if (!t) return [];
    const hay = (e) => [e.title, e.location, e.description, e.calendar].concat(e.attendees.map((p) => p.name)).join(' ').toLowerCase();
    return events.filter((e) => hay(e).includes(t)).sort((a, b) => a.start - b.start);
  }

  window.IslaParts.calStore = {
    ACCOUNTS: S.ACCOUNTS, CALENDARS: S.CALENDARS, find, calendar, account, calLabel, eventsOn, nextEvent, conflict,
    create, update, rsvp, remove, join, arrive, search,
    watch(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
  };
})();
