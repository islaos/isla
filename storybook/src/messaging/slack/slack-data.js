// Slack's fictional workspaces, channels, people and messages for the stories: a design studio's channels, direct messages, an app post, a thread and a mention.
import { chatGlyphs as g } from '../parts/glyphs.js';
import { me, msg, nameOf, people as p } from '../parts/people.js';

export const slackWorkspaces = [
  { id: 'norte', name: 'Studio Norte' },
  { id: 'trail', name: 'Trailhead Co-op', badge: 3 },
  { id: 'makers', name: 'Riverside Makers', dot: true },
];

const channel = (id, more) => ({ id, name: id, kind: 'channel', glyph: g.pound, ...more });
const dm = (id, name, more) => ({ id, name, kind: 'dm', face: true, ...more });

export const slackChats = [
  channel('design', {
    section: 'starred',
    mentions: 2,
    unread: true,
    topic: 'Boards, reviews and the onboarding redesign',
    members: 14,
    preview: 'Priya: can you check the empty state copy?',
    echo: { who: p.priya, text: 'Perfect, thank you! Merging the boards after lunch' },
  }),
  dm('marina', p.marina, {
    section: 'starred',
    presence: 'online',
    mentions: 1,
    preview: 'Lunch on Friday?',
    echo: { who: p.marina, text: 'Great, the place by the river then' },
  }),
  channel('general', {
    section: 'channels',
    topic: 'Studio-wide news',
    members: 32,
    preview: 'Jonas: Office closed on Monday',
    echo: { who: p.jonas, text: 'Noted, thanks' },
  }),
  channel('launch-week', {
    section: 'channels',
    unread: true,
    topic: 'Everything for the March launch',
    members: 9,
    preview: 'New channel',
    echo: { who: p.theo, text: 'Welcome aboard' },
  }),
  channel('client-harbor', {
    section: 'channels',
    glyph: g.lock,
    topic: 'Private: Harbor rebrand',
    members: 5,
    preview: 'Theo: Contract signed',
    echo: { who: p.theo, text: 'On it' },
  }),
  channel('random', {
    section: 'channels',
    muted: true,
    topic: 'Cats, plants and lunch spots',
    members: 30,
    preview: 'Sam: look at this fern',
    echo: { who: p.sam, text: 'Right?' },
  }),
  dm('theo', p.theo, {
    section: 'dms',
    presence: 'online',
    preview: 'Sending the contract now',
    echo: { who: p.theo, text: 'Got it, thanks Alex' },
  }),
  dm('priya', p.priya, {
    section: 'dms',
    presence: 'away',
    preview: 'Thanks for the notes!',
    echo: { who: p.priya, text: 'Talk tomorrow' },
  }),
  dm('jonas', `${p.jonas}, ${p.aiko}`, {
    section: 'dms',
    face: false,
    glyph: g.people,
    preview: 'Aiko: Sounds good',
    echo: { who: p.aiko, text: 'Sounds good to me' },
  }),
];

export const slackBot = 'Preview Bot';

// How a flat Slack thread names and tags senders and marks mentions.
export const slackFlat = {
  nameOf: nameOf(),
  tagOf: (from) => (from === slackBot ? 'APP' : undefined),
  mentionOf: (m) => m.mention,
};

const design = [
  msg('d1', p.priya, 'Pushed the new onboarding boards. Feedback by Thursday, please', '10:02', {
    day: 'Today',
    media: { kind: 'image', tone: 1, label: 'Onboarding board, step 1 to 4' },
    reactions: [
      { e: '🎉', n: 4 },
      { e: '👀', n: 2, mine: true },
    ],
  }),
  msg('d2', p.jonas, 'Board two is the strongest. The copy on step 3 feels long though', '10:15', {
    replies: { count: 3, who: [p.theo, p.priya, me], last: '12 min ago' },
  }),
  msg('d3', slackBot, 'Preview for onboarding-v3 is live', '10:31', {
    media: {
      kind: 'link',
      title: 'onboarding-v3 preview',
      site: 'preview.studionorte.example',
      text: 'Build 482, 4 screens changed',
    },
  }),
  msg('d4', 'me', 'I can trim step 3 today, Jonas', '11:02', { reactions: [{ e: '👍', n: 2 }] }),
  msg('d5', p.marina, 'Love the illustration on the welcome screen', '11:40'),
  msg('d6', p.priya, `@${me} can you check the empty state copy before the review?`, '14:20', { mention: true }),
];

const thread = [
  msg('r1', p.theo, 'Agreed. Two sentences max on step 3', '10:21'),
  msg('r2', p.priya, 'Fair. I will cut the second paragraph', '10:24'),
  msg('r3', 'me', 'I will draft a shorter version and drop it here', '14:20'),
];

const marina = [
  msg('k1', p.marina, 'Lunch on Friday?', '12:58', { day: 'Today' }),
  msg('k2', p.marina, 'The new place by the river opened', '12:58'),
];

export const slackMessages = {
  design,
  marina,
  general: [msg('g1', p.jonas, 'Office closed on Monday for the floor works', '09:00', { day: 'Today' })],
  theo: [msg('t1', p.theo, 'Sending the contract now', '13:10', { day: 'Today' })],
  'launch-week': [],
};

export const slackBase = {
  chats: slackChats,
  messages: slackMessages,
  threads: { d2: thread },
  workspace: 'norte',
  tab: 'home',
  navFolded: {},
  chat: 'design',
  threadDraft: '',
};

export const slackSections = [
  { id: 'starred', title: 'Starred' },
  { id: 'channels', title: 'Channels', action: { glyph: g.plus, label: 'Add a channel' } },
  { id: 'dms', title: 'Direct messages', action: { glyph: g.plus, label: 'New message' } },
];
