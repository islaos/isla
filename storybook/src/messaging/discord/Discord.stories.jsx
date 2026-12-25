// Apps/Discord stories: the app opening in the island, servers and channels, a channel with a bot post, a reply and a mention, typing, the voice lounge with who talks, the member list, search, empty, loading, both right click menus, a flow and a live story.
import { chatBase, openChat, receive, sendText, toggleReaction } from '../parts/chat-model.js';
import { ChatStory, chatFlow, menuOn } from '../parts/frame/ChatStory.jsx';
import { people as p } from '../parts/people.js';
import { DiscordPage } from './Discord.jsx';
import { discordBase } from './discord-data.js';

export default {
  title: 'Apps/Discord',
  render: (args) => <ChatStory app="discord" name="Discord" Page={DiscordPage} {...args} />,
  parameters: { isla: { end: 1.2 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (patch, steps = []) => chatFlow(discordBase, patch, steps);
const opened = (id, more = {}, steps = []) =>
  at({ ...openChat({ ...chatBase, ...discordBase, chat: null }, id), ...more }, steps);
const home = (more, steps) => opened('general', more, steps);
const story = (script, caption, end = 1.2) => ({ args: { script, caption }, parameters: { isla: { end } } });
const voiceAt = (t) => ({ call: { chat: 'lounge', kind: 'voice', at: t } });

export const Open = story(
  home({ open: false }, [[0.4, { open: true }]]),
  'The rest pill morphs to the Discord panel: the server rail at 80 ms, channels at 120, the channel at 170, members at 220.',
  1.6,
);
export const Channel = story(
  home({}),
  'A channel: round avatars, a BOT post with its card, an image, my reply quoting Omar, and a mention of me lit in the warning tint.',
);
export const Servers = story(
  home({ server: 'owls' }, [[0.4, { server: 'pixel' }]]),
  'The server rail: the pill grows from the unread dot to the 40 px bar in 200 ms; mentions as red badges.',
  1.2,
);
export const Typing = story(
  home({ typing: { chat: 'general', who: p.nadia } }),
  'Nadia is typing: the header status and a line under the last message.',
  2.4,
);
export const Reply = story(
  home({ replyTo: 'n6', draft: 'Sure, 8 pm works for me' }),
  'Replying: the quote rides above the boxed composer; Escape drops it.',
);
export const HoverToolbar = story(
  home({ hover: 'n3' }),
  'Hovering a message: quick reactions, reply and more on the raised toolbar.',
);
export const Reactions = story(
  home({}, [[0.4, (st, t) => toggleReaction(st, 'n4', '💧', t)]]),
  "A reaction lands on Omar's message with the 320 ms pop.",
  1.4,
);
export const VoiceSidebar = story(
  home(voiceAt(0)),
  'In voice: the people under Lounge get a green ring while they talk, Voice Connected counts up above my panel.',
  4,
);
export const VoiceStage = story(
  opened('lounge', voiceAt(0)),
  'The voice channel on the sheet: a tile per person, the ring follows whoever talks; mute, camera, screen share, disconnect.',
  4,
);
export const VoiceMuted = story(
  opened('lounge', { ...voiceAt(0), mic: false }),
  'Muted: my tile and my row carry the crossed microphone, the mute button turns solid.',
  2,
);
export const VoiceBeforeJoin = story(
  opened('focus'),
  'An empty voice channel before joining: what it is and the Join button.',
);
export const MembersHidden = story(
  home({}, [[0.4, { members: false }]]),
  'The member list slides out to the right in 200 ms and the channel takes its width.',
  1.2,
);
export const FoldedCategory = story(
  home({ navFolded: { text: true } }),
  'A folded category keeps the selected and unread channels.',
);
export const Search = story(
  home({ switcher: { query: 'pix', sel: 0 } }),
  'Ctrl+K: the switcher over the page, the same sheet every chat app uses.',
);
export const EmptyChannel = story(opened('showcase'), 'A channel with no messages starts with what it is for.');
export const Loading = story(
  home({ loading: true }),
  'Still loading: channel rows and flat messages as placeholders shaped like the content.',
);
export const RightClickChannel = story(
  home({ menu: menuOn('discord', 'chat', 'pixel-crit', 230, 250) }),
  'Right click on a channel: open, mark, pin, mute, archive, delete.',
);
export const RightClickMessage = story(
  home({ menu: menuOn('discord', 'message', 'n5', 600, 380) }),
  'Right click on my message: react, reply, copy, forward, pin, edit and delete.',
);

// Open Discord, go to #general, reply to the mention, Nadia answers,
// react, hop into the lounge, then Alt+Left back to the channel.
export const Flow = story(
  opened('pixel-crit', { open: false }, [
    [0.3, { open: true }],
    [1.4, (st) => openChat(st, 'general')],
    [2.4, { replyTo: 'n6', draft: 'Sure, 8 pm works for me' }],
    [3.4, (st, t) => sendText(st, t)],
    [4.0, { typing: { chat: 'general', who: p.nadia } }],
    [5.4, (st, t) => receive(st, 'general', { id: 'n7', from: p.nadia, text: 'Perfect, I will pin it' }, t)],
    [6.2, { hover: 'n7' }],
    [6.8, (st, t) => ({ ...toggleReaction(st, 'n7', '🙌', t), hover: null })],
    [7.8, (st, t) => ({ ...openChat(st, 'lounge'), ...voiceAt(t) })],
    [10.2, (st) => ({ ...openChat(st, 'general'), back: [] })],
  ]),
  'Open, pick a channel, reply to the mention, an answer lands, react, join the lounge, Alt+Left back.',
  11,
);

export const Interactive = {
  args: {
    script: home({}),
    interactive: true,
    caption:
      'Live: switch servers, open channels, join Lounge, mute and deafen, hide the member list, type and Enter, hover, right click, Ctrl+K, Escape.',
  },
  parameters: { isla: { end: 2 } },
};
