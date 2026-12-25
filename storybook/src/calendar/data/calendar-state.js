// The calendar stories' state: what the island shows (glance, card, app, meeting), the app's view, selection, compose and menu, and the island's size for each.
import { events as seed, now } from './events.js';
import { eventsOn } from './time.js';
import { cardHeight, cardSpec } from '../glance/TodayCard.jsx';
import { glanceWidth } from '../glance/GlancePill.jsx';
import { callHeight } from '../live/CallCard.jsx';
import { waitingHeight } from '../live/WaitingCard.jsx';

// `view`: rest (the glance in the pill), card, app, waiting, call or
// reminder. `mode`: agenda, week or month. `load`: ready, loading, empty,
// offline or signedOut. `compose`: null, quick or form. `minutes`: the
// story's now. `removed`, `added` and `rsvp` change the event list.
export const calBase = {
  view: 'app',
  mode: 'week',
  load: 'ready',
  minutes: now.minutes,
  selected: null,
  compose: null,
  quick: '',
  form: null,
  menu: null,
  toast: null,
  search: '',
  removed: [],
  added: [],
  rsvp: {},
  meeting: null,
  devices: { mic: true, cam: false, share: false },
  scope: null,
  scopePick: 'one',
  undoOf: null,
};

export function eventsOf(st) {
  const kept = seed
    .filter((e) => !st.removed?.includes(e.id))
    .map((e) => (st.rsvp?.[e.id] ? { ...e, rsvp: st.rsvp[e.id] } : e));
  return [...kept, ...(st.added ?? [])];
}

export const nextEvent = (st) => eventsOn(eventsOf(st), 0).find((e) => !e.allDay && e.end > st.minutes);

// calendar-final SPEC: the app 1040 x 680 radius 28 (CalendarView.qml
// baseWidth, baseHeight); cards 420 radius 34; the reminder banner the
// notification pill's 56 high, radius 26 (pill.spec.json).
export const appBox = { width: 1040, height: 680, radius: 28 };
export const waitingBox = { width: 420, height: waitingHeight() };
export const callBox = { width: 420, height: callHeight() };
export const reminderBox = { width: 404, height: 56, radius: 26 };

export function calendarSizer(family) {
  return (st) => {
    if (st.view === 'app') return { activity: 'app', w: appBox.width, h: appBox.height, r: appBox.radius };
    if (st.view === 'card')
      return { activity: 'card', w: cardSpec.width, h: cardHeight(st, eventsOn(eventsOf(st), 0)), r: cardSpec.radius };
    if (st.view === 'waiting')
      return { activity: 'waiting', w: waitingBox.width, h: waitingBox.height, r: cardSpec.radius };
    if (st.view === 'call') return { activity: 'call', w: callBox.width, h: callBox.height, r: cardSpec.radius };
    if (st.view === 'reminder')
      return { activity: 'reminder', w: reminderBox.width, h: reminderBox.height, r: reminderBox.radius };
    const next = nextEvent(st);
    return { activity: 'pager', w: next ? glanceWidth(next, st.minutes, family) : 120, h: 32, r: 16 };
  };
}
