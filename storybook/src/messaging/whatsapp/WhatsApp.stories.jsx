// Apps/WhatsApp stories: the app opening in the island, the chat list, status and calls, a conversation with media, replies, reactions and typing, the composer, search, the switcher, the folded list with recents, empty, loading, a call, both right click menus, a flow and a live story.
import { chatBase, openChat, receive, sendText, toggleReaction } from '../parts/chat-model.js';
import { ChatStory, chatFlow, menuOn } from '../parts/frame/ChatStory.jsx';
import { people as p } from '../parts/people.js';
import { WhatsAppPage } from './WhatsApp.jsx';
import { waBase } from './whatsapp-data.js';

const options = { escCloses: true, foldable: true };
const extend = (base) => ({
  call: (kind) => base.patch((st, at) => ({ call: { chat: st.chat, kind, at, camera: kind === 'video' } })),
});

export default {
  title: 'Apps/WhatsApp',
  render: (args) => (
    <ChatStory app="whatsapp" name="WhatsApp" Page={WhatsAppPage} options={options} extend={extend} {...args} />
  ),
  parameters: { isla: { end: 1.2 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (patch, steps = []) => chatFlow(waBase, patch, steps);
const opened = (id, more = {}, steps = []) => at({ ...openChat({ ...chatBase, ...waBase }, id), ...more }, steps);
const story = (script, caption, end = 1.2) => ({ args: { script, caption }, parameters: { isla: { end } } });

export const Open = story(
  at({ open: false }, [[0.4, { open: true }]]),
  'The rest pill morphs to the 900 x 620 panel; the list card reveals at 120 ms, the conversation pane at 170 ms.',
  1.6,
);
export const ChatList = story(
  at({}),
  'The list on its raised card: unread first in the accent, a mention disc on the group, muted chats with a neutral badge, Studio Norte pinned.',
);
export const Conversation = story(
  opened('marina'),
  'A conversation: day dividers, a photo with my reaction, a PDF, my reply quoting it, ticks gone blue.',
);
export const Group = story(
  opened('crew'),
  'A group: each sender named once per run, a face on the last bubble, reactions with mine ringed, a voice note.',
);
export const Typing = story(
  opened('marina', { typing: { chat: 'marina', who: p.marina } }),
  'Marina is typing: the header status and the dots bubble, both in story time.',
  2.4,
);
export const Reply = story(
  opened('marina', { replyTo: 'm7', draft: 'Deal. The good ones, I promise' }),
  'Replying: the quote rides above the field with a close button; Escape drops it.',
);
export const HoverToolbar = story(
  opened('marina', { hover: 'm4' }),
  'Hovering a message shows the quick reactions, reply and more, on the overlay at its top corner.',
);
export const Reactions = story(
  opened('crew', {}, [[0.4, (st, t) => toggleReaction(st, 'c6', '🎉', t)]]),
  'A reaction lands: the chip pops 0.6, 1.12, 1 over 320 ms.',
  1.4,
);
export const Search = story(at({ search: 'th' }), 'Searching the list: names and previews that hold "th".');
export const UnreadFilter = story(
  at({ filter: 'unread' }),
  'The Unread chip: only chats with news; muted ones stay neutral.',
);
export const Switcher = story(
  opened('marina', { switcher: { query: 'cl', sel: 0 } }),
  'Ctrl+K over any chat: type, arrows move, Enter opens. The same sheet picks where a forward goes.',
);
export const Folded = story(
  opened('marina', { folded: true }),
  'Ctrl+B folds the list: the conversation takes the width and recents ride in the header.',
);
export const Empty = story(
  at({ chat: null }),
  'No chat open: the pane says what is waiting and the keys that get there.',
);
export const NothingFound = story(at({ search: 'zebra' }), 'A search with no match says so in the list.');
export const Loading = story(
  opened('marina', { loading: true }),
  'Still loading: placeholders shaped like rows and bubbles, not a spinner.',
);
export const Call = story(
  opened('marina', { call: { chat: 'marina', kind: 'voice', at: 0.2 } }),
  'A voice call in the panel: it rings for 3 s, then the timer counts in green.',
  5,
);
export const Status = story(
  opened('marina', { tab: 'status' }),
  'The Status tab, hidden today: my status to add one, recent updates ringed in the accent with one arc per update, viewed ones in grey.',
);
export const StatusViewer = story(
  at({ tab: 'status' }, [
    [
      0.3,
      (st, t) => ({
        watching: { id: 'priya', at: t },
        statuses: st.statuses.map((x) => (x.id === 'priya' ? { ...x, seen: true, seenBefore: false } : x)),
      }),
    ],
  ]),
  'Watching Priya: each bar fills over 5 s of story time, then the next update; the row moves to Viewed once it closes. Escape closes it.',
  7,
);
export const Calls = story(
  opened('marina', { tab: 'calls' }),
  'The Calls tab: incoming and outgoing in green, missed in red with a count, video or voice on the right; a press calls back.',
);
export const RightClickChat = story(
  opened('marina', { menu: menuOn('whatsapp', 'chat', 'crew', 200, 236) }),
  'Right click on a chat (or Shift+F10): open, mark, pin, mute, archive, delete.',
);
export const RightClickMessage = story(
  opened('marina', { menu: menuOn('whatsapp', 'message', 'm6', 640, 380) }),
  'Right click on my message: react, reply, copy, forward, pin, edit and delete.',
);

// Open the app, open Marina, reply to her last message, she answers,
// react to it, then Alt+Left back to the chat before.
export const Flow = story(
  at({ open: false }, [
    [0.3, { open: true }],
    [1.4, (st) => openChat(st, 'theo')],
    [2.4, (st) => openChat(st, 'marina')],
    [3.2, { replyTo: 'm7', draft: 'Deal. The good ones, I promise' }],
    [4.4, (st, t) => sendText(st, t)],
    [5.0, { typing: { chat: 'marina', who: p.marina } }],
    [6.6, (st, t) => receive(st, 'marina', { id: 'm8', from: p.marina, text: 'Ha. Holding you to that' }, t)],
    [7.6, { hover: 'm8' }],
    [8.2, (st, t) => ({ ...toggleReaction(st, 'm8', '😂', t), hover: null })],
    [9.4, (st) => ({ ...openChat(st, 'theo'), back: [] })],
  ]),
  'Open, pick a chat, reply with a quote, a typed answer lands, react to it, Alt+Left back to Theo.',
  10.4,
);

export const Interactive = {
  args: {
    script: at({}),
    interactive: true,
    caption:
      'Live: click chats, type and press Enter (a reply comes back), hover to react, right click anything, Ctrl+K, Ctrl+B, Alt+Left, Escape.',
  },
  parameters: { isla: { end: 2 } },
};
