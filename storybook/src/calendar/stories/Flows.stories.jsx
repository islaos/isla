// Apps/Calendar/Flows stories: creating an event from the glance through quick add, joining a call from the reminder, deleting with Undo, and the Interactive calendar.
import { CalendarStory, scriptOf } from '../CalendarStory.jsx';
import { glyphs } from '../../kit/core/glyphs.js';

export default {
  title: 'Apps/Calendar/Flows',
  component: CalendarStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const typed = (text, from, step = 0.06) =>
  Array.from({ length: Math.ceil(text.length / 3) }, (_, i) => ({
    at: +(from + i * step).toFixed(2),
    state: { quick: text.slice(0, (i + 1) * 3) },
  }));

const sentence = 'Coffee with Ines Thursday 15:00 at Casa Verde';
const coffee = {
  id: 'new-1',
  cal: 'team',
  day: 2,
  start: 15 * 60,
  end: 16 * 60,
  title: 'Coffee with Ines',
  place: 'Casa Verde',
};

// Glance, card, Open Calendar, N, a sentence typed, Add: the island grows
// from the pill to the card to the app, quick add springs in, the chips
// fill as the words arrive, and the new event lands selected.
export const CreateEvent = {
  name: 'Create an event',
  args: {
    script: scriptOf({ view: 'rest' }, [
      { at: 0.6, state: { view: 'card' } },
      { at: 1.8, state: { view: 'app' } },
      { at: 3.0, state: { compose: 'quick', quick: '' } },
      ...typed(sentence, 3.5),
      {
        at: 5.0,
        state: {
          compose: null,
          added: [coffee],
          selected: 'new-1',
          toast: { text: 'Added Coffee with Ines', glyph: glyphs.check, tone: 'success', at: 5.0 },
        },
      },
    ]),
    caption: 'Pill, card, app, quick add, typing, Add. Scrub 3.5 to 4.5 s to watch the chips fill.',
  },
  parameters: { isla: { end: 7.5 } },
};

// The reminder, the waiting card, Join, the call, Leave.
export const JoinCall = {
  name: 'Join a call',
  args: {
    script: scriptOf({ view: 'rest', minutes: 10 * 60 + 50 }, [
      { at: 0.6, state: { view: 'reminder' } },
      { at: 2.2, state: { view: 'waiting', minutes: 10 * 60 + 58, meeting: { id: 'review', left: 108, at: 2.2 } } },
      {
        at: 4.6,
        state: { view: 'call', minutes: 11 * 60, meeting: { id: 'review', elapsed: 0, at: 4.6, speaking: 'tomas' } },
      },
      {
        at: 7.4,
        state: {
          view: 'rest',
          meeting: null,
          toast: { text: 'Left the call', glyph: glyphs.check, tone: 'neutral', at: 7.4 },
        },
      },
    ]),
    caption: 'Reminder, waiting card with its countdown, Join, the call, Leave.',
    height: 400,
  },
  parameters: { isla: { end: 9 } },
};

// Select, delete, Undo.
export const DeleteUndo = {
  name: 'Delete with undo',
  args: {
    script: scriptOf({}, [
      { at: 0.5, state: { selected: 'lunch' } },
      {
        at: 1.6,
        state: {
          selected: null,
          removed: ['lunch'],
          toast: { text: 'Deleted Lunch with Kofi', glyph: glyphs.trash, tone: 'neutral', undo: true, at: 1.6 },
        },
      },
      { at: 3.4, state: { removed: [], selected: 'lunch', toast: null } },
    ]),
    caption: 'Select, Delete, Undo: the event comes back selected.',
  },
  parameters: { isla: { end: 4.6 } },
};

export const Interactive = {
  args: {
    script: scriptOf({ view: 'rest' }),
    interactive: true,
    caption:
      'Click the pill for the card, Open Calendar for the app. Click, double click and right click the grid; N new, 1 2 3 views, E edit, Del delete, J join, Esc closes one layer.',
    height: 720,
  },
  parameters: { isla: { end: 1 } },
};
