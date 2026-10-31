// Registers Calendar with the explorer's apps: Super+Shift+C, a meeting about to start (with Join) and an invite answered from the banner (Yes, Maybe, No).
(function () {
  'use strict';

  const D = window.IslaParts.calDates;
  const S = window.IslaParts.calSamples;
  const store = window.IslaParts.calStore;
  const P = S.PEOPLE;
  const WORK = S.ACCOUNTS[0];

  // The meeting: 5 minutes from when it arrives, on the work calendar, with Meet.
  function meeting() {
    const start = new Date(Date.now() + 5 * D.MIN);
    start.setSeconds(0, 0);
    return {
      calendarId: 'work', title: 'Product sync', start, end: new Date(start.getTime() + 30 * D.MIN), ...S.meet('prd-sync-qvx'),
      description: 'Weekly check on the 2.4 launch: support load, the store listing, what slips to 2.5.',
      attendees: S.guests(WORK, [[P.ravi, 'accepted', true], [P.noor, 'accepted'], [P.jonas, 'accepted'], [P.ade, 'needsAction']]),
    };
  }

  // The invite: tomorrow 11:00 to 12:00, from Noor, not answered yet.
  function invite() {
    const t = S.slot(1, 11, 0, 60);
    return {
      calendarId: 'work', title: 'Q4 roadmap review', ...t, ...S.meet('qrd-mapr-vwz'), room: 'Harbor room, 3rd floor',
      invite: true, response: 'needsAction',
      description: 'Bring your top three bets for Q4 and what they replace.',
      attendees: S.guests({ email: WORK.email, response: 'needsAction' }, [[P.noor, 'accepted', true], [P.priya, 'accepted'], [P.jonas, 'needsAction']]),
    };
  }

  // notices.js: "Thu, Oct 8 · 12:00 to 13:30 · Renata Ayres invited voce@trabalho.example".
  const inviteBody = (e) => D.dateShort(e.start) + ' · ' + D.hm(e.start) + ' to ' + D.hm(e.end) + ' · Noor Haddad invited ' + WORK.email;
  const sampleInvite = invite();

  const SAMPLES = [
    {
      id: 'calendar-meeting',
      label: 'A meeting starting in 5 minutes',
      make: meeting,
      notification: { summary: 'Product sync', body: 'in 5 min · Google Meet · 5 people', actions: ['Join', 'Open'], icon: 'video', tone: '#62a0ea', when: 'now' },
      target: { event: 'calendar-meeting' },
      reply: false,
    },
    {
      id: 'calendar-invite',
      label: 'A calendar invite',
      make: invite,
      notification: { summary: 'Invite: Q4 roadmap review', body: inviteBody(sampleInvite), actions: ['Yes', 'Maybe', 'No'], icon: 'email_outline', tone: '#62a0ea', when: 'now' },
      target: { event: 'calendar-invite' },
      reply: false,
    },
  ];
  const ANSWERS = { Yes: 'accepted', Maybe: 'tentative', No: 'declined' };

  window.IslaApps.register({
    id: 'calendar',
    name: 'Calendar',
    icon: 'assets/img/icons/calendar.svg',
    keys: ['Super', 'Shift', 'C'],
    samples: SAMPLES,
    deliver: (sample) => store.arrive(sample.id, sample.make),
    // CalendarNotices.act: Yes, Maybe and No answer the invite without opening
    // anything; Join and Open open Calendar on the event, Join there.
    act(sample, label) {
      if (!ANSWERS[label]) return false;
      store.arrive(sample.id, sample.make);
      store.rsvp(sample.id, ANSWERS[label]);
      return true;
    },
  });
})();
