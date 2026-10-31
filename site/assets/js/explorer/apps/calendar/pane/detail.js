// Calendar's detail pane (EventDetail.qml): the hero, Google Meet with Join, the place, the room, the guests, the notes, the facts and the RSVP footer.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const K = window.IslaParts.appKit;
  const D = window.IslaParts.calDates;

  // detail-text.js: "Today, 14:00 to 15:00 · 1h" or "Friday, October 9 · all day".
  function when(ev, now) {
    const day = D.dayLabel(ev.start, now);
    if (ev.allDay) {
      const n = Math.round((ev.end - ev.start) / D.DAY);
      return day + (n > 1 ? ' to ' + D.dateLong(new Date(ev.end - D.DAY)) : '') + ' · all day';
    }
    return day + ', ' + D.span(ev) + ' · ' + D.dur(D.lengthMin(ev));
  }
  // The live pill: "in 8 min", "now · ends in 20 min", "ended"; nothing past 6 h ahead.
  function status(ev, now) {
    if (ev.allDay || ev.start - now > 6 * 3600000) return null;
    if (now < ev.start) return { text: D.rel(ev.start - now), kind: 'soon' };
    if (now < ev.end) return { text: 'now · ends ' + D.rel(ev.end - now), kind: 'now' };
    return { text: 'ended', kind: 'off' };
  }

  // DetailHero.qml: the calendar chip, Edit, Delete and Close; the title, the when line, the repeat and invite lines.
  function hero(v, ev, now) {
    const live = status(ev, now);
    const acts = [
      K.circle({ glyph: 'pencil_outline', label: 'Edit (E)', size: 28, glyphSize: 15, dim: true, onClick: () => v.edit() }),
      K.circle({ glyph: 'delete_outline', label: 'Delete (Del)', size: 28, glyphSize: 15, dim: true, onClick: () => v.remove() }),
      v.state.mode !== 'agenda' || v.state.searchOpen ? K.circle({ glyph: 'close', label: 'Close (Esc)', size: 28, glyphSize: 15, dim: true, onClick: () => v.closePane() }) : null,
    ];
    const chip = h('span', 'cd-cal', [glyph(ev.accountGlyph), h('i', 'cd-dot'), v.store.calLabel(v.store.calendar(ev.calendarId))]);
    const line = (g, text, accent) => h('span', 'cd-hline' + (accent ? ' is-accent' : ''), [glyph(g), text]);
    const host = (ev.attendees.find((p) => p.organizer) || {}).name || 'someone';
    const el = h('div', 'cd-hero' + (ev.invite ? ' is-invite' : ''), [
      h('div', 'cd-hero-top', [chip, h('span', 'cd-acts', acts)]),
      h('h3', 'cd-title', ev.title),
      h('div', 'cd-when', [h('span', null, when(ev, now)), live ? h('span', 'cd-live is-' + live.kind, live.text) : null]),
      ev.recurrenceText ? line('repeat', ev.recurrenceText) : null,
      ev.invite ? line('email_outline', 'Invite from ' + host + ', no reply yet', true) : null,
    ]);
    el.style.setProperty('--tone', ev.color);
    return el;
  }

  // MeetBlock.qml: the 40 px tile, "Google Meet", Join, the link with Copy.
  function meetBlock(v, ev) {
    const link = ev.meetUrl.replace(/^https?:\/\//, '');
    return h('div', 'cd-meet', [
      h('span', 'cd-meet-tile', glyph('video')),
      h('span', 'cd-meet-text', [h('b', null, 'Google Meet'), h('span', 'cd-meet-link', [link, K.circle({ glyph: 'copy', label: 'Copy link', size: 22, glyphSize: 13, dim: true, onClick: () => v.toast('Link copied: ' + link) })])]),
      K.pill({ small: true, accent: true, glyph: 'video', text: 'Join', onClick: () => v.join(ev.id) }),
    ]);
  }

  const infoLine = (g, text, extra) => h('div', 'cd-info', [glyph(g), h('span', 'cd-info-text', [h('span', null, text), extra || null])]);

  // People.qml + PersonRow.qml: "6 guests" with the answer counts, two columns past 3.
  function people(ev) {
    const rank = (p) => (p.organizer ? 0 : p.self ? 1 : 2);
    const list = ev.attendees.slice().sort((a, b) => rank(a) - rank(b));
    const c = { accepted: 0, tentative: 0, declined: 0, needsAction: 0 };
    list.forEach((p) => { c[p.response] += 1; });
    const counts = [c.accepted + ' yes'].concat(c.tentative ? c.tentative + ' maybe' : [], c.declined ? c.declined + ' no' : [], c.needsAction ? c.needsAction + ' no reply' : []).join(', ');
    const MARK = { accepted: 'check_circle', declined: 'close_circle', tentative: 'help_circle', needsAction: 'clock_outline' };
    const rows = list.map((p) => h('div', 'cd-person', [
      K.avatar(p.name, 24),
      h('span', 'cd-person-text', [h('span', null, p.self ? 'You' : p.name), h('span', p.organizer ? 'is-accent' : null, p.organizer ? 'Organizer' : D.RSVP_LABEL[p.response])]),
      glyph(MARK[p.response], 'cd-rsvp is-' + p.response),
    ]));
    return h('div', 'cd-people', [
      h('div', 'cd-people-head', [glyph('account_multiple'), h('b', null, list.length + (list.length === 1 ? ' guest' : ' guests')), h('span', null, counts)]),
      h('div', 'cd-people-grid' + (list.length > 3 ? ' is-two' : ''), rows),
    ]);
  }

  // Facts.qml: the reminder and "In the Work account · you@work.example".
  function facts(ev) {
    const r = ev.reminders.length ? (ev.reminders.length === 1 ? 'Reminder ' + D.dur(ev.reminders[0]) + ' before' : 'Reminders ' + ev.reminders.map(D.dur).join(' and ') + ' before') : 'No reminder';
    return h('div', 'cd-facts', [h('span', null, [glyph('bell_outline'), r]), h('span', null, [glyph(ev.accountGlyph), 'In the ' + ev.accountLabel + ' account · ' + ev.account])]);
  }

  // RsvpBar.qml: "Going?" (or "Your answer") with Yes, Maybe and No, and who answers.
  function rsvpBar(v, ev) {
    const ask = ev.response === 'needsAction';
    const chips = [['accepted', 'Yes'], ['tentative', 'Maybe'], ['declined', 'No']].map(([r, label]) => {
      const b = h('button', 'cd-answer' + (ev.response === r ? ' is-on is-' + r : ''), label);
      b.type = 'button';
      b.setAttribute('aria-pressed', String(ev.response === r));
      b.addEventListener('click', () => v.rsvp(ev.id, r));
      return b;
    });
    return h('div', 'cd-rsvp-bar', [
      h('div', 'cd-rsvp-head', [h('b', ask ? 'is-accent' : null, ask ? 'Going?' : 'Your answer'), h('span', 'cd-answers', chips)]),
      ask ? h('div', 'cd-as', [glyph(ev.accountGlyph), 'Reply as ', h('span', null, ev.account)]) : null,
    ]);
  }

  function detail(v) {
    const scroll = h('div', 'cd-scroll');
    const foot = h('div', 'cd-foot');
    const el = h('div', 'cd-detail', [scroll, foot]);
    function render(ev) {
      const now = new Date();
      const answerable = ev.attendees.some((p) => p.self) && !ev.attendees.some((p) => p.self && p.organizer);
      scroll.replaceChildren(...[
        hero(v, ev, now),
        ev.meetUrl ? meetBlock(v, ev) : null,
        ev.location ? infoLine('map_marker_outline', ev.location, K.pill({ small: true, ghost: true, glyph: 'open', text: 'Open in Maps', cls: 'is-link', onClick: () => v.toast('Opening in Maps: ' + ev.location.split(',')[0]) })) : null,
        ev.room ? infoLine('door', ev.room) : null,
        ev.focus ? infoLine('target', 'Focus time · shows as busy') : null,
        ev.attendees.length ? people(ev) : null,
        ev.description ? infoLine('text_long', ev.description) : null,
        facts(ev),
      ].filter(Boolean));
      foot.replaceChildren(...(answerable ? [rsvpBar(v, ev)] : []));
      foot.hidden = !answerable;
    }
    return { el, render };
  }

  window.IslaParts.calDetail = detail;
})();
