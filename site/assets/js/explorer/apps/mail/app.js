// Registers Mail with the explorer's apps: Super+Shift+M, and two sample banners as MailNotices.qml posts them (Open, Archive, Mark as read).
(function () {
  'use strict';

  const store = window.IslaParts.mailStore;
  const RAVI = { name: 'Ravi Menon', email: 'ravi.menon@work.example' };
  const PARCEL = { name: 'Parcelpoint', email: 'tracking@parcelpoint.example' };

  // notices.js: the sender as the title, "Subject · snippet" as the body.
  const notice = (from, subject, text) => ({
    summary: from.name,
    body: subject + ' · ' + text.replace(/\s+/g, ' '),
    actions: ['Open', 'Archive', 'Mark as read'],
    icon: 'email',
    tone: 'var(--accent)',
    when: 'now',
  });

  const SAMPLES = [
    {
      id: 'mail-person',
      label: 'An email from a colleague',
      message: { from: RAVI, subject: 'Lunch on Thursday?', text: 'There is a new ramen place two streets from the office. 12:30 on Thursday, before the planning call?' },
      extra: { category: 'primary', important: true },
    },
    {
      // The default rule is Primary; a rule with a From (Parcelpoint) lets
      // this Updates message through too (docs/mail: Notifications).
      id: 'mail-rule',
      label: 'An email a notification rule lets through',
      message: { from: PARCEL, subject: 'Delivered: your parcel PP 8841 2093', text: 'Left with the front desk at 14:12. Photo proof is in the app.' },
      extra: { category: 'updates' },
    },
  ].map((s) => Object.assign(s, { notification: notice(s.message.from, s.message.subject, s.message.text), target: { thread: s.id }, reply: false }));

  const deliver = (sample) => store.arrive(sample.id, sample.message, sample.extra);

  window.IslaApps.register({
    id: 'mail',
    name: 'Mail',
    icon: 'assets/img/icons/mail.svg',
    keys: ['Super', 'Shift', 'M'],
    samples: SAMPLES,
    deliver,
    // A reply from the banner lands in the conversation, as Reply does in the reader.
    reply(sample, text) {
      const t = deliver(sample);
      const from = t.messages[0].from;
      store.send({ mode: 'reply', to: [from], cc: [], bcc: [], subject: 'Re: ' + t.subject, text }, t.id);
    },
    // MailNotices.act: Archive and Mark as read act without opening anything.
    act(sample, label) {
      if (label !== 'Archive' && label !== 'Mark as read') return false;
      deliver(sample);
      if (label === 'Archive') store.act('archive', [sample.id]);
      else store.markRead(sample.id);
      return true;
    },
  });
})();
