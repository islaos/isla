// Registers Telegram with the explorer's apps: its key, and a direct message, a group mention and a group message to send as notifications.
(function () {
  'use strict';

  const tg = window.IslaParts.tg;
  const { clock } = window.IslaParts.webPage;

  // Telegram's notifications: the chat as the title, the sender before
  // the text in a group.
  const SAMPLES = [
    {
      id: 'telegram-dm',
      label: 'A Telegram message',
      chat: 'ines',
      who: 'ines',
      text: 'The ferry leaves at 8:40 tomorrow. Want me to get you a ticket too?',
    },
    {
      id: 'telegram-mention',
      label: 'A mention in a Telegram group',
      chat: 'rooftop',
      who: 'hana',
      mention: true,
      text: 'can you water the tomatoes on Thursday? I am away until Friday night.',
    },
    {
      id: 'telegram-group',
      label: 'A Telegram group message',
      chat: 'bookclub',
      who: 'dario',
      text: 'Next pick is up for a vote, the poll closes on Friday at noon.',
    },
  ];

  function notification(s) {
    const c = tg.chat(s.chat);
    const said = (s.mention ? '@sam ' : '') + s.text;
    const body = c.kind === 'group' ? tg.PEOPLE[s.who].name + ': ' + said : said;
    return { app: 'telegram', summary: c.name, body, when: 'now', actions: ['Mark as read', 'Reply'] };
  }

  window.IslaApps.register({
    id: 'telegram',
    name: 'Telegram',
    icon: 'assets/img/icons/telegram.svg',
    keys: ['Super', 'T'],
    samples: SAMPLES.map((s) => ({ id: s.id, label: s.label, notification: notification(s), target: { chat: s.chat }, reply: true })),
    deliver(sample) {
      const s = SAMPLES.find((x) => x.id === sample.id);
      if (!s || tg.state.delivered[s.id]) return;
      tg.state.delivered[s.id] = true;
      tg.add(s.chat, { who: s.who, time: clock(), text: s.text, mention: !!s.mention, fresh: true }, true);
    },
    reply(sample, text) {
      const c = tg.chat(sample.target.chat);
      tg.add(c.id, { out: true, time: clock(), text, fresh: true });
      c.unread = 0;
      c.mention = false;
    },
    // The banner's Mark as read: the chat counts as read, nothing opens.
    act(sample, label) {
      if (label !== 'Mark as read') return false;
      const c = tg.chat(sample.target.chat);
      c.unread = 0;
      c.mention = false;
      return true;
    },
  });
})();
