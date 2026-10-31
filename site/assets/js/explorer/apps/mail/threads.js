// Mail's sample mailbox: invented people and companies, every conversation dated from today so the list always reads fresh.
(function () {
  'use strict';

  const ME = { name: 'You', email: 'you@work.example' };
  const P = {
    noor: { name: 'Noor Haddad', email: 'noor.haddad@work.example' },
    jonas: { name: 'Jonas Weber', email: 'jonas.weber@work.example' },
    priya: { name: 'Priya Raman', email: 'priya.raman@work.example' },
    mei: { name: 'Mei Tanaka', email: 'mei.tanaka@mail.example' },
    lena: { name: 'Lena Varga', email: 'lena@vargastudio.example' },
    ade: { name: 'Ade Okafor', email: 'ade.okafor@work.example' },
    tomas: { name: 'Tomás Ruiz', email: 'tomas.ruiz@mail.example' },
    fernway: { name: 'Fernway Travel', email: 'deals@fernway.example' },
    kiln: { name: 'Kiln & Co.', email: 'hello@kilnandco.example' },
    club: { name: 'North Wall Climbing', email: 'club@northwall.example' },
    bank: { name: 'Tidewater Bank', email: 'statements@tidewaterbank.example' },
    parcel: { name: 'Parcelpoint', email: 'tracking@parcelpoint.example' },
    keys: { name: 'Quiet Keys forum', email: 'digest@quietkeys.example' },
    prize: { name: 'Prize Desk', email: 'winner@prize-desk.example' },
    weekly: { name: 'Lisbon Weekly', email: 'news@lisbonweekly.example' },
  };

  // A time `days` back from today at hh:mm.
  function at(days, hh, mm) {
    const d = new Date();
    d.setDate(d.getDate() - days);
    d.setHours(hh, mm, 0, 0);
    return d.getTime();
  }

  // One message: from, to, when, the plain text body.
  const msg = (from, to, date, text, extra) => Object.assign({ from, to, cc: [], date, text }, extra || {});

  function threads() {
    return [
      { id: 't-review', box: 'inbox', category: 'primary', subject: 'Design review notes', unread: true, important: true, labels: ['Team'],
        messages: [
          msg(P.noor, [ME, P.priya], at(1, 16, 20), 'Hi both,\n\nSharing the agenda for tomorrow. I want 20 minutes on the onboarding flow and 10 on the empty states.\n\nNoor'),
          msg(ME, [P.noor, P.priya], at(1, 17, 2), 'Works for me. I will bring the two layouts for the welcome screen.'),
          msg(P.noor, [ME, P.priya], at(0, 9, 41), 'Notes from today are in the doc. The short welcome won, and we keep the skip link on every step.\n\nCan you send the final copy by Friday?\n\nNoor'),
        ] },
      { id: 't-release', box: 'inbox', category: 'primary', subject: '2.4 release checklist', unread: true, attachments: [{ name: 'release-2.4-checklist.pdf', size: 184320 }],
        messages: [msg(P.jonas, [ME], at(0, 8, 57), 'Morning,\n\nThe 2.4 build passed on staging. The checklist is attached; two items still need an owner (the changelog and the store screenshots).\n\nCould you take the screenshots?\n\nJonas')] },
      { id: 't-copy', box: 'inbox', category: 'primary', subject: 'Onboarding copy, second pass', starred: true,
        messages: [
          msg(P.priya, [ME], at(1, 11, 14), 'I cut the welcome text to two lines and moved the privacy note under the button. Have a look when you can.'),
          msg(ME, [P.priya], at(1, 13, 30), 'Much better. One thought: "Set up later" reads clearer than "Skip".'),
        ] },
      { id: 't-climb', box: 'inbox', category: 'primary', subject: 'Saturday climbing?',
        messages: [msg(P.mei, [ME], at(2, 19, 5), 'The new routes on the east wall are up. Saturday at 10? I can bring the spare rope.\n\nMei')] },
      { id: 't-invoice', box: 'inbox', category: 'primary', subject: 'Invoice 2026-118 for October', labels: ['Receipts'], attachments: [{ name: 'invoice-2026-118.pdf', size: 96256 }],
        messages: [msg(P.lena, [ME], at(3, 10, 12), 'Hello,\n\nPlease find the October invoice attached: 14 illustrations for the help center, as agreed.\n\nThank you,\nLena Varga')] },
      { id: 't-fares', box: 'inbox', category: 'promotions', subject: 'Your fares to Lisbon dropped', unread: true,
        messages: [msg(P.fernway, [ME], at(0, 7, 3), 'Fares on the route you watched are lower this week: from 182 euros return, Tuesday and Wednesday departures.')] },
      { id: 't-kiln', box: 'inbox', category: 'promotions', subject: 'Autumn ceramics: 12 new pieces',
        messages: [msg(P.kiln, [ME], at(2, 12, 0), 'Glazed in small batches: mugs, bowls and a new speckled teapot. Shipping is free over 60 euros until Sunday.')] },
      { id: 't-route', box: 'inbox', category: 'social', subject: 'New routes set on the east wall', unread: true,
        messages: [msg(P.club, [ME], at(1, 18, 45), 'Seven new routes from 5c to 7a went up on the east wall. The bouldering cave closes on Monday for cleaning.')] },
      { id: 't-statement', box: 'inbox', category: 'updates', subject: 'Your October statement is ready',
        messages: [msg(P.bank, [ME], at(2, 6, 30), 'Your statement for the account ending 4417 is ready in online banking.')] },
      { id: 't-parcel', box: 'inbox', category: 'updates', subject: 'Your order is out for delivery', unread: true,
        messages: [msg(P.parcel, [ME], at(0, 6, 48), 'Parcel PP 8841 2093 arrives today between 13:00 and 16:00.')] },
      { id: 't-forum', box: 'inbox', category: 'forums', subject: 'Re: Lubing stabilizers without taking them apart',
        messages: [msg(P.keys, [ME], at(4, 21, 10), '3 new replies in a thread you follow. Top answer: a thin brush through the housing works for most plate mounted stabilizers.')] },
      { id: 't-slides', box: 'sent', category: '', subject: 'Slides for Thursday',
        messages: [msg(ME, [P.ade], at(1, 15, 4), 'Hi Ade,\n\nHere is the outline for Thursday: the release dates, the two open risks and the new support flow. I will send the slides tomorrow.')] },
      { id: 't-trip', box: 'drafts', category: '', subject: 'Trip dates', draft: true,
        messages: [msg(ME, [P.tomas], at(0, 10, 2), 'Tomás, would the 14th to the 18th work for you? The fares are lower midweek.')] },
      { id: 't-flight', box: 'archive', category: 'primary', subject: 'Booking confirmed: Porto to Lisbon', labels: ['Travel'],
        messages: [msg(P.fernway, [ME], at(9, 9, 15), 'Booking FW7Q2K is confirmed. Train 128 leaves Porto Campanhã at 08:39, coach 4, seat 61.')] },
      { id: 't-prize', box: 'spam', category: '', subject: 'You won a cruise, claim within 24 hours', unread: true,
        messages: [msg(P.prize, [ME], at(1, 3, 12), 'Congratulations, your address was selected. Confirm your details to claim the prize.')] },
      { id: 't-weekly', box: 'trash', category: '', subject: 'This week in Lisbon',
        messages: [msg(P.weekly, [ME], at(6, 8, 0), 'Five exhibitions, a night market and where to find the best pastel de nata this month.')] },
    ];
  }

  window.IslaParts.mailSamples = { ME, P, at, threads };
})();
