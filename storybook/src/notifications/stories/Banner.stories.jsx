// Notifications/Banner: the glance a new notification makes on the pill (alone, stacked, held), the banner it opens into (hover, expanded, app actions), the reply field's states and the quick actions menu.
import { notifBase } from '../data/notif-model.js';
import { NotifStory, notifStageWidth, notifStill } from '../NotifStage.jsx';

export default {
  title: 'Notifications/Banner',
  component: NotifStory,
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
  parameters: { isla: { end: 2.5 } },
};

const items = (...ids) => [...ids.map((id) => ({ id, unread: true })), ...notifBase.items];
const glance = (note, extra = {}) => ({ view: 'glance', note, arrivedAt: -1, stack: [], items: items(note), ...extra });
const banner = (note, extra = {}) => ({ view: 'banner', note, items: items(note), ...extra });

export const Glance = notifStill(
  glance('ana'),
  'A new message on the pill: the face with its app mark, one line of body and the ring of its 5 s.',
);

export const GlanceStacked = notifStill(
  glance('platform', { stack: ['ana', 'review'], items: items('platform', 'ana', 'review') }),
  'Two more arrived under it: a +2 count, and their edges peek under the island.',
);

export const GlanceHeld = notifStill(
  glance('ana', { hold: true, holdAt: 1 }),
  'The pointer is on it: the ring stops and dims until it leaves, so reading never races the timer.',
);

export const Rest = notifStill({}, 'The pill at rest. A press opens the notifications panel.');

export const RestDoNotDisturb = notifStill(
  { dnd: true },
  'Do not disturb is on: its glyph sits by the clock, and banners stay away.',
);

export const Banner = notifStill(
  banner('ana'),
  "The island grows into the banner: 440 wide, the picture 40, two lines of body, Reply and the app's action.",
);

export const BannerHover = notifStill(banner('ana'), 'Under the pointer, "now" gives way to the close button.', {
  forced: { hot: true },
});

export const AppActions = notifStill(
  banner('review'),
  'An app that cannot be answered: its own two actions share the row.',
);

export const LongCollapsed = notifStill(
  banner('long', { items: items('long', 'kenjiEarly') }),
  'A long message keeps to two lines; the chevron says there is more.',
);

export const Expanded = notifStill(
  banner('long', { expanded: true, items: items('long', 'kenjiEarly') }),
  'Expanded: the earlier message of the conversation above, the whole body under it.',
);

export const ExpandedThread = notifStill(
  banner('ana', { expanded: true, items: items('ana', 'anaPhotos', 'anaEarly') }),
  'A short message with history: expanding shows the conversation so far.',
);

export const ReplyEmpty = notifStill(
  banner('ana', { reply: { text: '', status: 'editing' } }),
  'Reply turns the actions into the field, focused, with Send dim until there is text.',
);

export const ReplyTyped = notifStill(
  banner('ana', { reply: { text: 'Yes, green on main. Go ahead.', status: 'editing' } }),
  'Enter or the accent button sends; Esc puts the field away.',
);

export const ReplySending = notifStill(
  banner('ana', { reply: { text: 'Yes, green on main. Go ahead.', status: 'sending' } }),
  'Sending: the text dims and locks, a spinner and the word say it is on its way.',
);

export const ReplySent = notifStill(
  banner('ana', { reply: { text: 'Yes, green on main. Go ahead.', status: 'sent' } }),
  'Sent: a check, then the banner closes by itself 0.7 s later.',
);

export const ReplyFailed = notifStill(
  banner('ana', { reply: { text: 'Yes, green on main. Go ahead.', status: 'failed' } }),
  'Not sent: the field rings in danger and the button tries again; the text is kept.',
);

export const QuickActions = notifStill(
  glance('ana', {
    hold: true,
    holdAt: 1,
    menu: { ids: ['ana'], x: notifStageWidth / 2 + 40, y: 48, bounds: { width: notifStageWidth, height: 460 } },
  }),
  "Right click on the glance: Reply, Mark as read, Mute for an hour, the app's settings and Dismiss. The ring waits while the menu is open.",
);
