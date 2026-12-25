// Apps/Slack stories: the app opening in the island, the workspace and sidebar, a channel with an app post, reactions and a mention, a direct message, the thread sheet, a huddle, search, empty, loading, both right click menus, a flow and a live story.
import { chatBase, openChat, receive, sendText, toggleReaction } from '../parts/chat-model.js';
import { ChatStory, chatFlow, menuOn } from '../parts/frame/ChatStory.jsx';
import { people as p } from '../parts/people.js';
import { SlackPage } from './Slack.jsx';
import { slackBase } from './slack-data.js';
import { threadReply } from './SlackThread.jsx';

const options = { thread: true };

export default {
  title: 'Apps/Slack',
  render: (args) => <ChatStory app="slack" name="Slack" Page={SlackPage} options={options} {...args} />,
  parameters: { isla: { end: 1.2 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (patch, steps = []) => chatFlow(slackBase, patch, steps);
const opened = (id, more = {}, steps = []) =>
  at({ ...openChat({ ...chatBase, ...slackBase, chat: null }, id), ...more }, steps);
const home = (more, steps) => opened('design', more, steps);
const story = (script, caption, end = 1.2) => ({ args: { script, caption }, parameters: { isla: { end } } });

export const Open = story(
  home({ open: false, chat: 'design' }, [[0.4, { open: true }]]),
  'The rest pill morphs to the Slack panel: the rails at 80 to 110 ms, the sidebar at 120, the channel at 170.',
  1.6,
);
export const Channel = story(
  home({}),
  'A channel: an image post with reactions (mine ringed), a thread summary, an APP post with a link card, and a mention of me lit in the warning tint.',
);
export const Workspace = story(
  home({ workspace: 'trail' }, [[0.4, { workspace: 'norte' }]]),
  "Isla's workspace rail: the pill grows from the unread dot to the selected bar in 200 ms; mentions as red badges.",
  1.2,
);
export const DirectMessage = story(
  opened('marina'),
  'A direct message: the face in the header, Active under the name.',
);
export const Typing = story(
  home({ typing: { chat: 'design', who: p.priya } }),
  'Priya is typing: the header status and a line under the last message.',
  2.4,
);
export const ThreadOpen = story(
  home({}, [[0.3, { thread: 'd2' }]]),
  'Opening a thread: the 400 px sheet slides in from 24 px in 180 ms and the channel gives way.',
  1.2,
);
export const HoverToolbar = story(
  home({ hover: 'd3' }),
  'Hovering a message: quick reactions, reply, reply in thread and more, on the raised toolbar.',
);
export const Reactions = story(
  home({}, [[0.4, (st, t) => toggleReaction(st, 'd5', '❤️', t)]]),
  "A reaction lands on Marina's message with the 320 ms pop.",
  1.4,
);
export const FoldedSection = story(
  home({ navFolded: { channels: true } }),
  'A folded section keeps the selected and unread channels, as Slack does.',
);
export const Huddle = story(
  home({ call: { chat: 'design', kind: 'huddle', at: 0 } }),
  "A live huddle: the success tint bar at the sidebar's foot with the timer, mute and leave; the header button lit.",
  4,
);
export const Search = story(
  home({ switcher: { query: 'des', sel: 0 } }),
  'Ctrl+K or the top bar: the switcher over the page, the same sheet every chat app uses.',
);
export const EmptyChannel = story(opened('launch-week'), 'A new channel with no messages starts with what it is for.');
export const Loading = story(
  home({ loading: true }),
  'Still loading: sidebar rows and flat messages as placeholders shaped like the content.',
);
export const RightClickChannel = story(
  home({ menu: menuOn('slack', 'chat', 'general', 260, 330) }),
  'Right click on a channel: open, mark, pin, mute, archive, delete.',
);
export const RightClickMessage = story(
  home({ menu: menuOn('slack', 'message', 'd2', 560, 300) }),
  'Right click on a message: react, reply, reply in thread, copy, forward, pin.',
);

// Open Slack, see the mention, reply in the channel, open the thread and
// answer there, react, close the thread, go to Marina and back.
export const Flow = story(
  opened('general', { open: false }, [
    [0.3, { open: true }],
    [1.4, (st) => openChat(st, 'design')],
    [2.4, { draft: 'On it, sending notes in 10' }],
    [3.2, (st, t) => sendText(st, t)],
    [4.0, { thread: 'd2' }],
    [4.8, { threadDraft: 'Shorter version: "Pick a plan. You can change it later."' }],
    [5.6, (st, t) => threadReply(st, t)],
    [6.6, (st, t) => receive(st, 'design', { id: 'd7', from: p.priya, text: 'Thank you!' }, t)],
    [7.4, (st, t) => toggleReaction(st, 'd7', '🎉', t)],
    [8.2, { thread: null }],
    [9.0, (st) => openChat(st, 'marina')],
    [10.0, (st) => ({ ...openChat(st, 'design'), back: [] })],
  ]),
  'Open, answer the mention, reply in a thread, react, close the sheet, visit a DM and come back.',
  11,
);

export const Interactive = {
  args: {
    script: home({}),
    interactive: true,
    caption:
      'Live: pick channels, fold sections, switch workspaces, type and Enter, hover for the toolbar, open a thread (T), right click, start a huddle, Ctrl+K, Escape.',
  },
  parameters: { isla: { end: 2 } },
};
