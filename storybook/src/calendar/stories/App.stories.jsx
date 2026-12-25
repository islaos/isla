// Apps/Calendar/App stories: the week, agenda and month views, the event detail, search, the right click menu, and the empty, loading, offline and signed-out states.
import { CalendarStory, menuAt, still } from '../CalendarStory.jsx';

export default {
  title: 'Apps/Calendar/App',
  component: CalendarStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Week = still(
  {},
  'The week from 08:00 to 21:00 with no scroll: titles wrap, the free block is dashed, today sits on a fill with the now line.',
);
export const Agenda = still(
  { mode: 'agenda' },
  'Agenda: sticky day heads, faces of who is coming, and how soon for today.',
);
export const Month = still({ mode: 'month' }, 'Month: three events per day at most, then "+N more".');
export const Detail = still(
  { selected: 'review' },
  'An event selected: the grid gives way to the detail pane; Join turns primary ten minutes before.',
);
export const DetailSoon = still(
  { selected: 'review', minutes: 10 * 60 + 53 },
  'Seven minutes to go: Join is the primary action.',
);
export const Search = still({ mode: 'agenda', search: 'review' }, 'Search filters the agenda as you type.');
export const SearchNothing = still(
  { mode: 'agenda', search: 'yoga' },
  'Nothing matches: the empty state offers to clear the search.',
);
export const EventMenu = still(
  { selected: 'review', menu: menuAt('review', 470, 200) },
  'Right click on an event: open, join, answer, edit, duplicate, move and delete.',
);
export const Empty = still({ load: 'empty' }, 'An empty week keeps its grid; a note floats over it with New event.');
export const EmptyAgenda = still({ load: 'empty', mode: 'agenda' }, 'Nothing coming up in the agenda.');
export const Loading = still({ load: 'loading' }, 'Syncing: placeholder blocks breathe where events usually sit.');
export const Offline = still(
  { load: 'offline' },
  'Offline: the status line says so in warning and how old the events are.',
);
export const SignedOut = still(
  { load: 'signedOut' },
  'No account: the whole body is one empty state with Add account.',
);
