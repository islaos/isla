// Telegram's fictional chats, folders and messages for the stories: friends, a work group, a pinned saved space, a channel with posts, photos, a voice note, replies and reactions.
import { chatGlyphs as g } from '../parts/glyphs.js';
import { me, msg, people as p } from '../parts/people.js';

export const tgChats = [
  {
    id: 'saved',
    name: 'Saved Messages',
    kind: 'dm',
    glyph: g.bookmark,
    folder: 'personal',
    pinned: true,
    preview: 'coast-trail-map.pdf',
    time: '09:02',
    echo: null,
  },
  {
    id: 'nadia',
    name: p.nadia,
    kind: 'dm',
    folder: 'personal',
    presence: 'online',
    pinned: true,
    preview: 'Sending the photos from the market',
    time: '14:30',
    unread: 3,
    echo: { who: p.nadia, text: 'Ha, deal. Same stall next week?' },
  },
  {
    id: 'harbor',
    name: 'Harbor rebrand',
    kind: 'group',
    folder: 'work',
    members: '6 members, 3 online',
    preview: 'Theo: Client approved the palette',
    time: '14:12',
    unread: 7,
    mention: true,
    echo: { who: p.theo, text: 'Great, moving to type next' },
  },
  {
    id: 'sky',
    name: 'Night Sky Notes',
    kind: 'channel',
    folder: 'personal',
    glyph: g.star,
    members: '12,480 subscribers',
    preview: 'Tonight: the Lyrids peak after midnight',
    time: '13:00',
    unread: 2,
    muted: true,
  },
  {
    id: 'omar',
    name: p.omar,
    kind: 'dm',
    folder: 'work',
    presence: 'away',
    preview: 'You: The invoice is attached',
    time: '11:48',
    echo: { who: p.omar, text: 'Received, thank you' },
  },
  {
    id: 'clara',
    name: p.clara,
    kind: 'dm',
    folder: 'personal',
    preview: 'Voice message (0:31)',
    time: 'Yesterday',
    echo: { who: p.clara, text: 'Talk soon!' },
  },
  {
    id: 'running',
    name: 'Sunday runners',
    kind: 'group',
    folder: 'personal',
    members: '24 members',
    preview: 'Lucas: 7 am at the bridge',
    time: 'Yesterday',
    unread: 12,
    muted: true,
    echo: { who: p.lucas, text: 'See you there' },
  },
  {
    id: 'aiko',
    name: p.aiko,
    kind: 'dm',
    folder: 'work',
    preview: 'Sticker',
    time: 'Mon',
    echo: { who: p.aiko, text: 'Yes!' },
  },
];

// Folders as Telegram's tabs: each counts its chats with news.
export const tgFolders = [
  { id: 'all', text: 'All' },
  { id: 'personal', text: 'Personal' },
  { id: 'work', text: 'Work' },
  { id: 'unread', text: 'Unread' },
];

export const inFolder = (folder) => (c) => {
  if (folder === 'unread') return Boolean(c.unread || c.marked);
  return folder === 'all' || c.folder === folder;
};

const nadia = [
  msg('t1', p.nadia, 'Are you at the flower market?', '10:12', { day: 'Yesterday' }),
  msg('t2', 'me', 'Just left. Got the tulips', '10:20', { status: 'read' }),
  msg('t3', p.nadia, 'Sending the photos from the market', '14:26', {
    day: 'Today',
    media: { kind: 'image', tone: 1, label: 'Market stall with tulips' },
    reactions: [{ e: '❤️', n: 1, mine: true }],
  }),
  msg('t4', p.nadia, 'The yellow ones were 3 for 10', '14:27'),
  msg('t5', 'me', 'Bargain. Grab me a bunch next time?', '14:28', { reply: 't4', status: 'read' }),
  msg('t6', p.nadia, 'Only if you bring coffee', '14:30', { media: { kind: 'voice', duration: '0:09', played: 0 } }),
];

const harbor = [
  msg('h1', p.theo, 'Client approved the palette', '14:02', {
    day: 'Today',
    reactions: [
      { e: '🎉', n: 4, mine: true },
      { e: '👏', n: 2 },
    ],
  }),
  msg('h2', p.priya, 'Uploading the final swatches', '14:05', {
    media: { kind: 'file', name: 'harbor-palette.pdf', size: '1.1 MB, PDF', type: 'pdf' },
  }),
  msg('h3', 'me', 'Nice work, both of you', '14:08', { status: 'read' }),
  msg('h4', p.theo, `@${me} can you start on the type pairings?`, '14:12', { reply: 'h3', mention: true }),
];

const sky = [
  msg('k1', 'Night Sky Notes', 'Clear skies forecast for most of the coast this week', '09:00', { day: 'Today' }),
  msg(
    'k2',
    'Night Sky Notes',
    'Tonight: the Lyrids peak after midnight. Look north east, away from the city lights',
    '13:00',
    {
      media: { kind: 'image', tone: 3, label: 'Star trails over a hill' },
      reactions: [
        { e: '🔥', n: 212 },
        { e: '❤️', n: 96 },
      ],
    },
  ),
];

export const tgMessages = {
  nadia,
  harbor,
  sky,
  saved: [],
  omar: [
    msg('o1', 'me', 'The invoice is attached', '11:48', {
      day: 'Today',
      status: 'sent',
      media: { kind: 'file', name: 'invoice-0412.pdf', size: '84 KB, PDF', type: 'pdf' },
    }),
  ],
};

export const tgBase = { chats: tgChats, messages: tgMessages, filter: 'all' };
