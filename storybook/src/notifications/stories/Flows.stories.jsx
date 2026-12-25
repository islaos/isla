// Notifications/Flows: a note arrives and times out, one is opened, expanded, answered and closes itself, three stack up, the panel is cleared and undone, Do not disturb keeps one quiet, and the whole thing live.
import { glyphs } from '../../kit/core/glyphs.js';
import { arrive, notifBase } from '../data/notif-model.js';
import { NotifStory, notifScript } from '../NotifStage.jsx';

export default {
  title: 'Notifications/Flows',
  component: NotifStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const comes = (id) => (st, at) => arrive(st, id, at);
const text = 'Yes, green on main. Go ahead.';

export const ArriveAndTimeout = {
  args: {
    script: notifScript({}, [{ at: 0.6, state: comes('ana') }]),
    caption:
      'The pill grows into the glance, the ring empties over 5 s, and it folds back; the message waits in Pending.',
  },
  parameters: { isla: { end: 7 } },
};

export const ReplyFromTheBanner = {
  args: {
    script: notifScript({ items: [{ id: 'anaEarly', unread: true }, ...notifBase.items] }, [
      { at: 0.5, state: comes('ana') },
      { at: 1.6, state: { view: 'banner', from: 'glance' } },
      { at: 2.6, state: { expanded: true } },
      { at: 3.6, state: { expanded: false, reply: { text: '', status: 'editing' } } },
      ...[...text].map((_, i) => ({
        at: 4.1 + i * 0.045,
        state: { reply: { text: text.slice(0, i + 1), status: 'editing' } },
      })),
      {
        at: 5.8,
        state: (st) => ({
          reply: { text, status: 'sending', at: 5.8 },
          items: st.items.map((i) => ({ ...i, unread: false })),
        }),
      },
    ]),
    caption:
      'A message arrives, a press opens the banner, the chevron shows the conversation, Reply, type, send: Sending, Sent, and the island folds back.',
  },
  parameters: { isla: { end: 9 } },
};

export const StackOfThree = {
  args: {
    script: notifScript({}, [
      { at: 0.5, state: comes('review') },
      { at: 1.5, state: comes('platform') },
      { at: 2.3, state: comes('ana') },
    ]),
    caption:
      'Three in a row: each new one drops in on top, the count climbs and the edges of the others peek under the island.',
  },
  parameters: { isla: { end: 8.5 } },
};

export const ClearAllAndUndo = {
  args: {
    script: notifScript({ view: 'rest' }, [
      { at: 0.4, state: { view: 'history' } },
      {
        at: 1.8,
        state: (st) => ({
          items: [],
          undo: { items: st.items },
          toast: { text: `Cleared ${st.items.length} notifications`, glyph: glyphs.clearAll, at: 1.8 },
        }),
      },
      { at: 4.0, state: (st) => ({ items: st.undo.items, undo: null, toast: null }) },
    ]),
    caption: 'Open the panel, Clear all: it empties at once and a toast offers Undo, which puts everything back.',
    height: 560,
  },
  parameters: { isla: { end: 5.5 } },
};

export const DoNotDisturbQuiet = {
  args: {
    script: notifScript({ dnd: true }, [
      { at: 0.6, state: comes('platform') },
      { at: 1.8, state: { view: 'history' } },
    ]),
    caption: 'With Do not disturb on, a message makes no glance; it lands in Pending, where the panel shows it.',
    height: 560,
  },
  parameters: { isla: { end: 3.5 } },
};

export const Interactive = {
  args: {
    script: notifScript(),
    interactive: true,
    caption:
      'Send notes with the buttons. Hover holds a glance, a press opens it, right click for quick actions, Reply and Enter to send (Esc backs out). Press the clock for the panel: open a stack, Do not disturb, dismiss a row, Clear all and Undo.',
    height: 640,
  },
  parameters: { isla: { end: 1, timeline: false } },
};
