// Notifications/History: the panel the island opens into, with Pending and Earlier as conversations, a conversation opened, Do not disturb, a long day, the row menu, the cleared state with Undo and the caught up state.
import { glyphs } from '../../kit/core/glyphs.js';
import { notifBase } from '../data/notif-model.js';
import { NotifStory, notifStageWidth, notifStill } from '../NotifStage.jsx';

export default {
  title: 'Notifications/History',
  component: NotifStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
  parameters: { isla: { end: 2 } },
};

const thread = [
  { id: 'ana', unread: true },
  { id: 'anaPhotos', unread: true },
  { id: 'anaEarly', unread: true },
];
const day = [...thread, ...notifBase.items];
const panel = (extra = {}) => ({ view: 'history', items: day, ...extra });
const tall = { height: 680 };

export const Panel = notifStill(
  panel(),
  "Pending first, then Earlier. Ana's three messages stack under the newest, with a count.",
  tall,
);

export const ConversationOpen = notifStill(
  panel({ open: ['ana'] }),
  'A press on a stack opens it: every message as a line, each one opening its banner.',
  tall,
);

export const AllRead = notifStill(
  panel({ items: day.map((i) => ({ ...i, unread: false })) }),
  'Nothing pending: one Earlier section, and Mark all as read rests disabled.',
  tall,
);

export const DoNotDisturb = notifStill(
  panel({ dnd: true }),
  "Do not disturb is on: the head's button is lit and a note says where new ones go, with Turn off.",
  tall,
);

const many = ['long', 'kenjiEarly', 'platform', 'ana', 'anaPhotos', 'anaEarly', 'review', 'updates', 'lena', 'invoice'];
export const LongDay = notifStill(
  panel({ items: many.map((id, i) => ({ id, unread: i < 6 })), open: ['ana', 'kenji'] }),
  'More than fits: the panel stops at 600 tall, the list scrolls under a soft edge, the actions stay put.',
  { height: 760 },
);

export const RowMenu = notifStill(
  panel({
    menu: {
      ids: ['ana', 'anaPhotos', 'anaEarly'],
      x: notifStageWidth / 2 + 20,
      y: 150,
      bounds: { width: notifStageWidth, height: 680 },
    },
  }),
  'Right click on a conversation: its quick actions act on all of it.',
  tall,
);

export const Cleared = notifStill(
  {
    view: 'history',
    items: [],
    undo: { items: day },
    toast: { text: 'Cleared 8 notifications', glyph: glyphs.clearAll, at: 0 },
  },
  'Clear all empties the panel at once, and the toast offers Undo for a few seconds (today it asks first).',
  tall,
);

export const CaughtUp = notifStill(
  { view: 'history', items: [] },
  'Nothing left: the caught up state, with one line on where new ones go.',
  tall,
);
