// The right click menu of an event: open, join and copy the call, the answer as checks, edit, duplicate, move to another calendar, and delete.
import { glyphs } from '../../kit/core/glyphs.js';
import { calendars } from '../data/events.js';

// Proposed (CalendarView.qml has no event menu today; the card's rows
// only open the app): the kit's ContextMenu, answers as checked rows so
// the current one reads at a glance, Delete last and in danger.
export function eventMenu(event) {
  const answer = event.rsvp ?? 'yes';
  const call = event.meet
    ? [
        { text: 'Join video call', glyph: glyphs.video, shortcut: 'J', action: 'join' },
        { text: 'Copy call link', glyph: glyphs.copy, action: 'copy' },
      ]
    : [];
  const answers = event.guests?.length
    ? [
        { separator: true },
        { text: 'Going', checked: answer === 'yes', action: 'answer-yes' },
        { text: 'Maybe', checked: answer === 'maybe', action: 'answer-maybe' },
        { text: 'Not going', checked: answer === 'no', action: 'answer-no' },
      ]
    : [];
  return [
    { header: event.title },
    { text: 'Open', glyph: glyphs.openInNew, shortcut: 'Enter', action: 'open' },
    ...call,
    ...answers,
    { separator: true },
    { text: 'Edit', glyph: glyphs.pencil, shortcut: 'E', action: 'edit' },
    { text: 'Duplicate', glyph: glyphs.copy, shortcut: 'Ctrl D', action: 'duplicate' },
    {
      text: 'Move to calendar',
      glyph: glyphs.calendarToday,
      sub: calendars
        .filter((c) => c.id !== 'holidays')
        .map((c) => ({ text: c.name, checked: c.id === event.cal, action: `move-${c.id}` })),
    },
    { separator: true },
    { text: 'Delete', glyph: glyphs.trash, shortcut: 'Del', danger: true, action: 'delete' },
  ];
}
