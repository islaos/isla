// Calendar's sample week: two accounts (Work and Personal), their calendars, and invented events placed around today so the views always read fresh.
(function () {
  'use strict';

  const D = window.IslaParts.calDates;

  const ACCOUNTS = [
    { id: 'work', label: 'Work', email: 'you@work.example', glyph: 'briefcase' },
    { id: 'personal', label: 'Personal', email: 'you@mail.example', glyph: 'account' },
  ];
  const CALENDARS = [
    { id: 'work', accountId: 'work', name: 'Work', color: '#62a0ea', primary: true },
    { id: 'releases', accountId: 'work', name: 'Releases team', color: '#57c08a', primary: false },
    { id: 'personal', accountId: 'personal', name: 'Personal', color: '#f6a33a', primary: true },
    { id: 'family', accountId: 'personal', name: 'Family', color: '#c061cb', primary: false },
  ];
  const PEOPLE = {
    noor: { name: 'Noor Haddad', email: 'noor.haddad@work.example' },
    jonas: { name: 'Jonas Weber', email: 'jonas.weber@work.example' },
    priya: { name: 'Priya Raman', email: 'priya.raman@work.example' },
    ade: { name: 'Ade Okafor', email: 'ade.okafor@work.example' },
    lena: { name: 'Lena Varga', email: 'lena@vargastudio.example' },
    ravi: { name: 'Ravi Menon', email: 'ravi.menon@work.example' },
    mei: { name: 'Mei Tanaka', email: 'mei.tanaka@mail.example' },
  };

  // `day` from today, at h:m, for `min` minutes.
  function slot(day, h, m, min) {
    const start = D.addDays(D.dayStart(new Date()), day);
    start.setHours(h, m, 0, 0);
    return { start, end: new Date(start.getTime() + min * D.MIN) };
  }
  function allDay(day, days) {
    const start = D.addDays(D.dayStart(new Date()), day);
    return { start, end: D.addDays(start, days || 1), allDay: true };
  }
  // Guests: me first with my answer, the organizer, the rest with theirs.
  function guests(me, list) {
    const out = [{ name: 'You', email: me.email, self: true, response: me.response || 'accepted', organizer: !!me.organizer }];
    for (const [p, response, organizer] of list) out.push(Object.assign({ response, organizer: !!organizer }, p));
    return out;
  }
  const meet = (code) => ({ meetUrl: 'https://meet.google.com/' + code, meetCode: code });

  // The calendar's fields on an event (shape.js): colour, account, labels.
  function shape(e) {
    const cal = CALENDARS.find((c) => c.id === e.calendarId);
    const acct = ACCOUNTS.find((a) => a.id === cal.accountId);
    return Object.assign({
      allDay: false, location: '', room: '', description: '', meetUrl: '', meetCode: '', attendees: [],
      response: 'accepted', invite: false, readOnly: false, focus: false, recurrenceText: '', reminders: [10],
    }, e, {
      calendar: cal.name, color: cal.color, primary: cal.primary, accountId: acct.id,
      accountLabel: acct.label, accountGlyph: acct.glyph, account: acct.email,
    });
  }

  function events() {
    const W = ACCOUNTS[0];
    const P = PEOPLE;
    return [
      { id: 'ev-standup', calendarId: 'work', title: 'Standup', ...slot(0, 9, 30, 15), ...meet('stn-dqpw-kfa'), recurrenceText: 'Every weekday',
        attendees: guests(W, [[P.noor, 'accepted', true], [P.jonas, 'accepted'], [P.priya, 'accepted']]) },
      { id: 'ev-focus', calendarId: 'work', title: 'Focus: onboarding copy', ...slot(0, 10, 30, 90), focus: true, reminders: [] },
      { id: 'ev-review', calendarId: 'work', title: 'Design review', ...slot(0, 14, 0, 45), ...meet('dsr-kqfm-wto'),
        description: 'Agenda: the onboarding flow (20 min), empty states (10 min), open questions.',
        attendees: guests(W, [[P.noor, 'accepted', true], [P.jonas, 'accepted'], [P.priya, 'accepted'], [P.ade, 'tentative'], [P.lena, 'needsAction']]) },
      { id: 'ev-1on1', calendarId: 'work', title: '1:1 with Noor', ...slot(0, 16, 30, 30), ...meet('noo-rhad-dad'),
        attendees: guests(W, [[P.noor, 'accepted', true]]) },
      { id: 'ev-climb', calendarId: 'personal', title: 'Climbing', ...slot(0, 19, 0, 90), location: 'North Wall gym, Rua das Flores 41, Lisbon', reminders: [30] },
      { id: 'ev-release', calendarId: 'releases', title: '2.4 release window', ...allDay(1) },
      { id: 'ev-planning', calendarId: 'work', title: 'Sprint planning', ...slot(1, 10, 0, 60), ...meet('spr-plan-nng'), room: 'Harbor room, 3rd floor',
        attendees: guests(W, [[P.jonas, 'accepted', true], [P.noor, 'accepted'], [P.priya, 'accepted'], [P.ravi, 'needsAction'], [P.ade, 'declined']]) },
      { id: 'ev-lunch', calendarId: 'personal', title: 'Lunch with Mei', ...slot(1, 12, 30, 60), location: 'Casa Verde, Rua do Norte 12, Lisbon' },
      { id: 'ev-dinner', calendarId: 'family', title: 'Dinner at Lia\'s', ...slot(1, 20, 0, 120), location: 'Rua da Rosa 88, Lisbon' },
      { id: 'ev-research', calendarId: 'work', title: 'User interviews', ...slot(2, 9, 0, 120), ...meet('usr-intv-wks'),
        attendees: guests(W, [[P.priya, 'accepted', true], [P.lena, 'accepted']]) },
      { id: 'ev-dentist', calendarId: 'personal', title: 'Dentist', ...slot(2, 15, 30, 45), location: 'Clínica Sorriso, Avenida Paris 7, Lisbon', reminders: [60] },
      { id: 'ev-demo', calendarId: 'work', title: 'Demo day', ...slot(3, 16, 0, 60), ...meet('dem-oday-qrt'),
        attendees: guests(W, [[P.ade, 'accepted', true], [P.noor, 'accepted'], [P.jonas, 'accepted'], [P.priya, 'tentative']]) },
      { id: 'ev-bday', calendarId: 'family', title: 'Mum\'s birthday', ...allDay(4) },
      { id: 'ev-retro', calendarId: 'releases', title: 'Release retro', ...slot(-1, 15, 0, 45), ...meet('ret-roqa-zkx'),
        attendees: guests(W, [[P.jonas, 'accepted', true], [P.noor, 'accepted']]) },
      { id: 'ev-yoga', calendarId: 'personal', title: 'Yoga', ...slot(-2, 7, 30, 60), location: 'Estúdio Luz, Rua Augusta 5, Lisbon' },
      { id: 'ev-hike', calendarId: 'personal', title: 'Hike in Sintra', ...slot(5, 9, 0, 300), location: 'Sintra station, Sintra' },
      { id: 'ev-offsite', calendarId: 'work', title: 'Team offsite', ...allDay(8, 2), location: 'Quinta do Vale, Óbidos' },
    ].map(shape);
  }

  window.IslaParts.calSamples = { ACCOUNTS, CALENDARS, PEOPLE, slot, guests, meet, shape, events };
})();
