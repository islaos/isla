// Fictional notifications for the stories: apps, senders, bodies and their actions (the site is public, so no real people or messages).
import { glyphs } from '../../kit/core/glyphs.js';

// Apps as AppIcon takes them ({name, glyph, tone}); `reply` when the app
// can be answered from the banner (NotificationCenter.replyTarget).
export const noteApps = {
  whatsapp: { name: 'WhatsApp', glyph: glyphs.whatsapp, tone: 1, reply: true },
  slack: { name: 'Slack', glyph: glyphs.slack, tone: 3, reply: true },
  discord: { name: 'Discord', glyph: glyphs.discord, tone: 4, reply: true },
  telegram: { name: 'Telegram', glyph: glyphs.telegram, tone: 0, reply: true },
  calendar: { name: 'Calendar', glyph: glyphs.calendarToday, tone: 0, reply: false },
  mail: { name: 'Mail', glyph: glyphs.mail, tone: 4, reply: false },
  system: { name: 'System', glyph: glyphs.settings, tone: 2, reply: false },
};

// Each note: `app`, `from` (the summary, a person or a channel), `face`
// (a person's name for the Avatar, or a glyph for an app or channel),
// `body`, `ago` (minutes before the story's "now"), `actions` (the app's
// buttons besides Reply), `thread` (the conversation it joins).
export const notes = {
  ana: {
    app: 'whatsapp',
    from: 'Ana Ribeiro',
    face: 'Ana Ribeiro',
    body: 'Did the build pass? I want to cut the release before standup.',
    ago: 0,
    actions: ['Mark as read'],
    thread: 'ana',
  },
  anaPhotos: {
    app: 'whatsapp',
    from: 'Ana Ribeiro',
    face: 'Ana Ribeiro',
    body: 'Also, the staging link is in the release doc, second section.',
    ago: 1,
    actions: ['Mark as read'],
    thread: 'ana',
  },
  anaEarly: {
    app: 'whatsapp',
    from: 'Ana Ribeiro',
    face: 'Ana Ribeiro',
    body: 'Are you around this morning?',
    ago: 3,
    actions: ['Mark as read'],
    thread: 'ana',
  },
  pixel: {
    app: 'discord',
    from: '#general',
    glyph: glyphs.discord,
    body: 'Mika: the pixel jam theme is up, vote before Friday.',
    ago: 0,
    actions: ['Mark as read'],
    thread: 'pixel',
  },
  tgDana: {
    app: 'telegram',
    from: 'Dana Whitfield',
    face: 'Dana Whitfield',
    body: 'Landing at nine, can you grab the keys from the front desk?',
    ago: 0,
    actions: ['Mark as read'],
    thread: 'dana',
  },
  platform: {
    app: 'slack',
    from: '#platform',
    glyph: glyphs.slack,
    body: 'Tomas Vale: build is green on main, staging is open again.',
    ago: 0,
    actions: ['Mark as read'],
    thread: 'platform',
  },
  review: {
    app: 'calendar',
    from: 'Design review in 10 min',
    glyph: glyphs.calendarToday,
    body: 'Room 4, with Iris Moreau and Kenji Ota. Bring the island motion notes.',
    ago: 2,
    actions: ['Join', 'Snooze'],
    thread: 'review',
  },
  updates: {
    app: 'system',
    from: 'Updates ready',
    glyph: glyphs.sync,
    body: '12 packages, restart when you can.',
    ago: 5,
    actions: ['Restart'],
    thread: 'updates',
  },
  lena: {
    app: 'whatsapp',
    from: 'Lena Park',
    face: 'Lena Park',
    body: 'Sending the photos from the trip tonight, the good ones at least.',
    ago: 12,
    actions: ['Mark as read'],
    thread: 'lena',
  },
  invoice: {
    app: 'mail',
    from: 'Invoice 1042 paid',
    glyph: glyphs.mail,
    body: 'Harbor Studio, two attachments. The receipt is in your inbox.',
    ago: 26,
    actions: ['Open'],
    thread: 'invoice',
  },
  long: {
    app: 'slack',
    from: 'Kenji Ota',
    face: 'Kenji Ota',
    body: 'Went through the motion notes. The banner should grow out of the pill, not fade in on top of it, and the reply field should stay put while you type. I left two questions in the doc about the stack, mostly about what happens when four arrive at once.',
    ago: 0,
    actions: ['Mark as read'],
    thread: 'kenji',
  },
  kenjiEarly: {
    app: 'slack',
    from: 'Kenji Ota',
    face: 'Kenji Ota',
    body: 'Reading the motion notes now.',
    ago: 9,
    actions: ['Mark as read'],
    thread: 'kenji',
  },
};

export const appOf = (id) => noteApps[notes[id].app];

export const canReply = (id) => Boolean(appOf(id).reply);

// "now", "2 min", "1 h": how long ago, in the shell's words.
export function agoText(minutes) {
  if (minutes < 1) return 'now';
  if (minutes < 60) return `${minutes} min`;
  return `${Math.floor(minutes / 60)} h`;
}

// The body as a spoken sentence that ends once, for labels that go on.
export const spoken = (body) => body.replace(/[.!?]+$/, '');

// The other notes of `id`'s conversation among `ids`, oldest first.
export function threadOf(id, ids) {
  const key = notes[id].thread;
  return ids.filter((other) => other !== id && notes[other].thread === key).sort((a, b) => notes[b].ago - notes[a].ago);
}
