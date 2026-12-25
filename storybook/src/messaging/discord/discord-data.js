// Discord's fictional servers, channels, voice rooms, members and messages for the stories: a pixel art community with a bot, a mention, a reply and a lively voice lounge.
import { chatGlyphs as g } from '../parts/glyphs.js';
import { me, msg, nameOf, people as p } from '../parts/people.js';

export const discordBot = 'Dewdrop';

export const discordServers = [
  { id: 'home', name: 'Direct messages', glyph: g.discord, badge: 2 },
  { separator: true },
  { id: 'pixel', name: 'Pixel Garden' },
  { id: 'owls', name: 'Night Owls', badge: 4 },
  { id: 'makers', name: 'Riverside Makers', dot: true },
  { id: 'trail', name: 'Trail Runners' },
];

const text = (id, section, more) => ({ id, name: id, kind: 'channel', section, glyph: g.pound, ...more });
const voice = (id, name, more) => ({ id, name, kind: 'voice', section: 'voice', glyph: g.volumeHigh, ...more });

export const discordChats = [
  text('welcome', 'info', { glyph: g.information, topic: 'Start here: rules and roles' }),
  text('announcements', 'info', { glyph: g.bell, unread: true, topic: 'News from the garden keepers' }),
  text('general', 'text', {
    mentions: 1,
    unread: true,
    topic: 'Say hi, share what you are drawing',
    echo: { who: p.nadia, text: 'Ooh, post it when it is done!' },
  }),
  text('pixel-crit', 'text', {
    topic: 'Ask for feedback, give it kindly',
    echo: { who: p.sam, text: 'Try a darker outline on the left' },
  }),
  text('showcase', 'text', {
    topic: 'Finished pieces only',
    echo: { who: p.omar, text: 'Saved to my inspiration folder' },
  }),
  text('jam-week', 'text', {
    topic: 'The spring jam: theme drops Friday',
    echo: { who: p.lucas, text: 'Count me in' },
  }),
  text('off-topic', 'text', {
    muted: true,
    topic: 'Plants, snacks and everything else',
    echo: { who: p.ines, text: 'Ha' },
  }),
  voice('lounge', 'Lounge', { members: [p.marina, p.theo, p.nadia] }),
  voice('focus', 'Focus room', { members: [] }),
];

export const discordSections = [
  { id: 'info', title: 'Information' },
  { id: 'text', title: 'Text channels', action: { glyph: g.plus, label: 'Create a channel' } },
  { id: 'voice', title: 'Voice channels', action: { glyph: g.plus, label: 'Create a voice channel' } },
];

// The member list: online first, then offline, as Discord groups them.
export const discordMembers = [
  { name: p.nadia, presence: 'online', role: 'Keeper', activity: 'Drawing in Aseprite' },
  { name: p.marina, presence: 'online', activity: 'In Lounge' },
  { name: p.sam, presence: 'away' },
  { name: discordBot, presence: 'online', bot: true, activity: 'Watching #showcase' },
  { name: p.omar, presence: 'offline' },
  { name: p.lucas, presence: 'offline' },
  { name: p.ines, presence: 'offline' },
];

// How a flat Discord thread names and tags senders and marks mentions.
export const discordFlat = {
  nameOf: nameOf(),
  tagOf: (from) => (from === discordBot ? 'BOT' : undefined),
  mentionOf: (m) => m.mention,
  round: true,
};

const general = [
  msg('n1', p.nadia, 'Morning, gardeners! The spring jam theme drops on Friday', '09:12', {
    day: 'Today',
    reactions: [
      { e: '🌱', n: 9 },
      { e: '🎉', n: 5, mine: true },
    ],
  }),
  msg('n2', discordBot, 'New in #showcase: "Lighthouse at dusk" by Omar', '09:40', {
    media: { kind: 'link', title: 'Lighthouse at dusk', site: 'showcase', text: '64 x 64, 12 colours' },
  }),
  msg('n3', p.sam, 'Working on a tiny tileset for it. Sneak peek', '10:05', {
    media: { kind: 'image', tone: 2, label: 'A 16 px tileset, grass and water' },
  }),
  msg('n4', p.omar, 'The water tiles are lovely. Animated?', '10:07'),
  msg('n5', 'me', 'Four frames, it loops in the preview', '10:09', { reply: 'n4', reactions: [{ e: '🔥', n: 3 }] }),
  msg('n6', p.nadia, `@${me} could you run the critique stream on Saturday?`, '11:30', { mention: true }),
];

export const discordMessages = {
  general,
  welcome: [
    msg('w1', p.nadia, 'Welcome to Pixel Garden. Be kind, credit your sources, have fun.', 'Mar 2', { day: 'March 2' }),
  ],
  'pixel-crit': [
    msg('c1', p.lucas, 'First try at a walk cycle. What feels off?', '08:44', {
      day: 'Today',
      media: { kind: 'image', tone: 3, label: 'Walk cycle, 6 frames' },
    }),
  ],
  showcase: [],
};

export const discordBase = {
  chats: discordChats,
  messages: discordMessages,
  server: 'pixel',
  navFolded: {},
  chat: 'general',
  members: true,
  mic: true,
  deaf: false,
};
