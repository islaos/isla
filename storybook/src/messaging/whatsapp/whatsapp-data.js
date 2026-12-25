// WhatsApp's fictional chats and messages for the stories: a friend, a climbing group, work and family, with photos, a voice note, a file, replies and reactions.
import { chatGlyphs as g } from '../parts/glyphs.js';
import { msg, people as p } from '../parts/people.js';

export const waChats = [
  {
    id: 'marina',
    name: p.marina,
    kind: 'dm',
    presence: 'online',
    preview: 'Saturday still on? I found the trail map',
    time: '14:28',
    unread: 2,
    echo: { who: p.marina, text: 'Perfect, I will bring the map. See you at 8!' },
  },
  {
    id: 'crew',
    name: 'Climbing crew',
    kind: 'group',
    members: 'Nadia, Sam, Theo, you',
    preview: 'Theo: Wall opens at 9 tomorrow',
    time: '14:05',
    unread: 12,
    mention: true,
    echo: { who: p.theo, text: 'Count me in for the early slot' },
  },
  {
    id: 'studio',
    name: 'Studio Norte',
    kind: 'group',
    members: 'Jonas, Priya, you',
    preview: 'Priya: Final boards are in the folder',
    time: '13:47',
    pinned: true,
    echo: { who: p.priya, text: 'Thanks! I will review them tonight' },
  },
  {
    id: 'theo',
    name: p.theo,
    kind: 'dm',
    presence: 'online',
    preview: 'Ha, that was the best part',
    time: '12:10',
    echo: { who: p.theo, text: 'Agreed. Next round is on me' },
  },
  {
    id: 'book',
    name: 'Thursday book club',
    kind: 'group',
    members: 'Clara, Inês, Omar, you',
    preview: 'Clara: Chapter 9 is a lot',
    time: '11:32',
    unread: 4,
    muted: true,
    echo: { who: p.clara, text: 'See you all Thursday' },
  },
  {
    id: 'rafael',
    name: p.rafael,
    kind: 'dm',
    preview: 'You: Sent the invoice, thanks again',
    time: 'Yesterday',
    echo: { who: p.rafael, text: 'Received, all good' },
  },
  {
    id: 'priya',
    name: p.priya,
    kind: 'dm',
    presence: 'away',
    preview: 'Voice message (0:42)',
    time: 'Yesterday',
    echo: { who: p.priya, text: 'Got it, talk soon' },
  },
  {
    id: 'building',
    name: 'Building 12 residents',
    kind: 'group',
    members: '86 residents',
    preview: 'Lucas: Water is back on',
    time: 'Tuesday',
    muted: true,
    echo: { who: p.lucas, text: 'Thanks for checking' },
  },
  { id: 'ines', name: p.ines, kind: 'dm', preview: 'Photo', time: 'Monday', echo: { who: p.ines, text: 'Love it' } },
];

const marina = [
  msg('m1', p.marina, 'Morning! Did you see the forecast for the weekend?', '09:12', { day: 'Yesterday' }),
  msg('m2', 'me', 'Sun both days. Finally', '09:20', { status: 'read' }),
  msg('m3', 'me', 'Should we do the coast trail instead of the ridge?', '09:20', { status: 'read' }),
  msg('m4', p.marina, 'Yes! Longer but flatter. Here is the view from the last time', '09:31', {
    media: { kind: 'image', tone: 0, label: 'Photo of a hill at sunset' },
    reactions: [{ e: '😍', n: 1, mine: true }],
  }),
  msg('m5', p.marina, 'Saturday still on? I found the trail map', '14:26', {
    day: 'Today',
    media: { kind: 'file', name: 'coast-trail-map.pdf', size: '2.4 MB, PDF', type: 'pdf' },
  }),
  msg('m6', 'me', 'Still on. 8:00 at the station?', '14:27', {
    reply: 'm5',
    status: 'read',
    reactions: [{ e: '👍', n: 1 }],
  }),
  msg('m7', p.marina, 'Works for me. Bring the good snacks this time', '14:28'),
];

const crew = [
  msg('c1', p.theo, 'Who is in for Thursday night?', '13:40', { day: 'Today' }),
  msg('c2', p.nadia, 'Me, after 7', '13:42', { reactions: [{ e: '🔥', n: 2 }] }),
  msg('c3', p.sam, 'Same. My shoulder is finally fine', '13:44'),
  msg('c4', p.sam, 'Mostly', '13:44', { reactions: [{ e: '😂', n: 3, mine: true }] }),
  msg('c5', 'me', 'In. Can someone lend a harness?', '13:58', { status: 'read' }),
  msg('c6', p.theo, 'I have a spare, medium', '14:02', { reply: 'c5' }),
  msg('c7', p.theo, 'Wall opens at 9 tomorrow', '14:05', { media: { kind: 'voice', duration: '0:18', played: 0 } }),
];

const studio = [
  msg('s1', p.priya, 'Final boards are in the folder', '13:47', {
    day: 'Today',
    media: { kind: 'image', tone: 2, label: 'Moodboard picture' },
  }),
  msg('s2', p.jonas, 'These look great. The second one especially', '13:50'),
];

export const waMessages = {
  marina,
  crew,
  studio,
  theo: [msg('t1', p.theo, 'Ha, that was the best part', '12:10', { day: 'Today' })],
};

// Status updates (WhatsApp's Status tab): `count` updates, `seen` how
// many I watched; each update is a token scene with a caption.
export const waStatus = [
  {
    id: 'marina',
    name: p.marina,
    time: 'Today, 13:10',
    updates: [
      { tone: 0, caption: 'Coast trail, take two' },
      { tone: 2, caption: 'Lunch with a view' },
    ],
  },
  { id: 'nadia', name: p.nadia, time: 'Today, 11:48', updates: [{ tone: 3, caption: 'New route set at the wall' }] },
  {
    id: 'priya',
    name: p.priya,
    time: 'Today, 09:02',
    updates: [
      { tone: 1, caption: 'Studio at sunrise' },
      { tone: 4, caption: 'Boards, almost done' },
      { tone: 0, caption: 'Coffee number two' },
    ],
  },
  {
    id: 'theo',
    name: p.theo,
    time: 'Yesterday, 21:30',
    seen: true,
    updates: [{ tone: 2, caption: 'Home before the rain' }],
  },
];

// The call log (WhatsApp's Calls tab): `dir` in, out or missed.
export const waCalls = [
  { id: 'k1', chat: 'marina', kind: 'voice', dir: 'in', when: 'Today, 12:40', length: '6 min' },
  { id: 'k2', chat: 'priya', kind: 'video', dir: 'missed', when: 'Today, 10:15' },
  { id: 'k3', chat: 'crew', kind: 'voice', dir: 'out', when: 'Yesterday, 19:02', length: '22 min' },
  { id: 'k4', chat: 'theo', kind: 'video', dir: 'out', when: 'Yesterday, 08:30', length: '3 min' },
  { id: 'k5', chat: 'rafael', kind: 'voice', dir: 'missed', when: 'Monday, 17:44', count: 2 },
  { id: 'k6', chat: 'ines', kind: 'voice', dir: 'in', when: 'Monday, 09:12', length: '11 min' },
];

export const waBase = { chats: waChats, messages: waMessages, statuses: waStatus, calls: waCalls };

export const waActions = { newChat: g.plus, menu: g.dotsVertical };
