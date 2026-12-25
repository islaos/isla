// Apps/Calendar/Compose stories: quick add reading a sentence, a clash, the full form for a new and an existing event, delete with Undo, and the repeating-event question.
import { formOf } from '../calendar-act.js';
import { CalendarStory, still } from '../CalendarStory.jsx';
import { events } from '../data/events.js';

export default {
  title: 'Apps/Calendar/Compose',
  component: CalendarStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const review = events.find((e) => e.id === 'review');

export const QuickAddEmpty = still(
  { compose: 'quick', quick: '' },
  'Quick add opens under the toolbar with a hint of what it reads.',
);
export const QuickAdd = still(
  { compose: 'quick', quick: 'Coffee with Ines Thursday 15:00 at Casa Verde' },
  'What it understood, as chips: the day, the time, the place and the calendar it guessed.',
);
export const QuickAddClash = still(
  { compose: 'quick', quick: 'Design sync today 11:15 for 30 min' },
  'A clash shows before you add, not after.',
);
export const FormCreate = still(
  {
    compose: 'form',
    form: formOf(null, {
      title: 'Coffee with Ines',
      day: 2,
      start: 15 * 60,
      end: 16 * 60,
      place: 'Casa Verde',
      cal: 'home',
      guests: ['ines'],
    }),
  },
  'More options: the full form, one labelled row per field, Save on Ctrl+Enter.',
);
export const FormEdit = still(
  { selected: 'review', compose: 'form', form: formOf(review) },
  'Edit uses the same form, filled.',
);
export const FormNoTitle = still(
  { compose: 'form', form: { ...formOf(null), tried: true } },
  'Saving with no title says what is missing at the field.',
);
export const DeleteUndo = still(
  {
    removed: ['lunch'],
    toast: { text: 'Deleted Lunch with Kofi', glyph: 0xf0a7a, tone: 'neutral', undo: true, at: 0 },
  },
  'Delete has no confirmation: the event goes at once and the toast offers Undo for 5.6 s.',
);
export const RecurringScope = still(
  { selected: 'standup-wed', compose: 'scope', scope: 'standup-wed', scopePick: 'one' },
  'A repeating event asks which ones, the only delete that asks anything.',
);
