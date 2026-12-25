// Apps/Telegram stories: the app opening in the island, the list with pinned chats and folder tabs, a conversation with a photo, a reply and a voice note, a group, a channel, Saved Messages, typing, reactions, search, empty, loading, a call, both right click menus, a flow and a live story.
import { chatBase, openChat, receive, sendText, toggleReaction } from '../parts/chat-model.js';
import { ChatStory, chatFlow, menuOn } from '../parts/frame/ChatStory.jsx';
import { people as p } from '../parts/people.js';
import { TelegramPage } from './Telegram.jsx';
import { tgBase } from './telegram-data.js';

const options = { escCloses: true };
const extend = (base) => ({ call: (kind) => base.patch((st, at) => ({ call: { chat: st.chat, kind, at } })) });

export default {
  title: 'Apps/Telegram',
  render: (args) => (
    <ChatStory app="telegram" name="Telegram" Page={TelegramPage} options={options} extend={extend} {...args} />
  ),
  parameters: { isla: { end: 1.2 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (patch, steps = []) => chatFlow(tgBase, patch, steps);
const opened = (id, more = {}, steps = []) => at({ ...openChat({ ...chatBase, ...tgBase }, id), ...more }, steps);
const story = (script, caption, end = 1.2) => ({ args: { script, caption }, parameters: { isla: { end } } });

export const Open = story(
  at({ open: false }, [[0.4, { open: true }]]),
  'The rest pill morphs to the 960 x 660 panel; the list card reveals at 120 ms, the chat at 170 ms.',
  1.6,
);
export const ChatList = story(
  at({}),
  'The list: Saved Messages and Nadia pinned, a mention disc on the work group, muted chats with neutral badges, folder tabs counting their news.',
);
export const Conversation = story(
  opened('nadia'),
  'A conversation: a photo with my reaction, my reply quoting Nadia, ticks gone blue, a voice note.',
);
export const Group = story(
  opened('harbor'),
  'A group: senders named once per run, reactions with mine ringed, a PDF, a reply to me.',
);
export const Channel = story(
  opened('sky'),
  'A channel I follow: posts without senders, big reaction counts, and the Mute bar where the composer would be.',
);
export const SavedMessages = story(opened('saved'), 'Saved Messages with nothing saved yet: what it is for.');
export const Typing = story(
  opened('nadia', { typing: { chat: 'nadia', who: p.nadia } }),
  'Nadia is typing: the header status and the dots bubble, both in story time.',
  2.4,
);
export const Reply = story(
  opened('nadia', { replyTo: 't6', draft: 'Flat white, two sugars?' }),
  'Replying: the quote rides above the field with a close button; Escape drops it.',
);
export const VoiceComposer = story(
  opened('nadia'),
  'An empty field: the send button is a microphone until there is text.',
);
export const Reactions = story(
  opened('nadia', {}, [[0.4, (st, t) => toggleReaction(st, 't4', '😂', t)]]),
  'A reaction lands with the 320 ms pop.',
  1.4,
);
export const WorkFolder = story(
  at({ filter: 'work' }),
  'The Work folder tab: only its chats, the count on each tab is chats with news.',
);
export const Search = story(at({ search: 'ru' }), 'Searching the list: names and previews that hold "ru".');
export const Switcher = story(
  opened('nadia', { switcher: { query: 'ha', sel: 0 } }),
  'Ctrl+K over any chat: type, arrows move, Enter opens.',
);
export const Empty = story(
  at({ chat: null }),
  'No chat open: the pane counts the news and lists the keys that get there.',
);
export const NothingFound = story(at({ search: 'zebra' }), 'A search with no match says so in the list.');
export const Loading = story(
  opened('nadia', { loading: true }),
  'Still loading: placeholders shaped like rows and bubbles.',
);
export const Call = story(
  opened('nadia', { call: { chat: 'nadia', kind: 'voice', at: 0.2 } }),
  'A voice call in the panel: it rings for 3 s, then the timer counts in green.',
  5,
);
export const RightClickChat = story(
  opened('nadia', { menu: menuOn('telegram', 'chat', 'harbor', 220, 250) }),
  'Right click on a chat (or Shift+F10): open, mark, pin, mute, archive, delete.',
);
export const RightClickMessage = story(
  opened('nadia', { menu: menuOn('telegram', 'message', 't5', 700, 400) }),
  'Right click on my message: react, reply, copy, forward, pin, edit and delete.',
);

// Open Telegram, open the group, then Nadia, reply to her voice note, she
// answers, react, then Alt+Left back to the group.
export const Flow = story(
  at({ open: false }, [
    [0.3, { open: true }],
    [1.4, (st) => openChat(st, 'harbor')],
    [2.4, (st) => openChat(st, 'nadia')],
    [3.2, { replyTo: 't6', draft: 'Flat white, two sugars?' }],
    [4.2, (st, t) => sendText(st, t)],
    [4.8, { typing: { chat: 'nadia', who: p.nadia } }],
    [6.2, (st, t) => receive(st, 'nadia', { id: 't7', from: p.nadia, text: 'You remembered. Deal' }, t)],
    [7.0, { hover: 't7' }],
    [7.6, (st, t) => ({ ...toggleReaction(st, 't7', '❤️', t), hover: null })],
    [8.8, (st) => ({ ...openChat(st, 'harbor'), back: [] })],
  ]),
  'Open, pick a chat, reply with a quote, a typed answer lands, react to it, Alt+Left back to the group.',
  9.8,
);

export const Interactive = {
  args: {
    script: at({}),
    interactive: true,
    caption: 'Live: switch folders, open chats, type and Enter, hover, right click, call, Ctrl+K, Alt+Left, Escape.',
  },
  parameters: { isla: { end: 2 } },
};
