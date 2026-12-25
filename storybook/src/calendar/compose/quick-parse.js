// Quick add's reading of a sentence: the day, the start time, how long, the place and the calendar, with what is left as the title, and the events it would overlap.
import { eventsOn, weekdayOf } from '../data/time.js';

const weekdays = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
const dayPattern = /\b(today|tomorrow|mon|tue|wed|thu|fri|sat|sun)[a-z]*\b/i;
const timePattern = /\b(?:at )?(\d{1,2}):(\d{2})\b|\b(?:at )?(\d{1,2})\s?(am|pm)\b/i;
const lengthPattern = /\bfor (\d+)\s?(min|minutes|h|hours?)\b/i;
const placePattern = /\b(?:at|in) ([A-Z][\w'-]*(?: [A-Z][\w'-]*)*)/;
const calendarPattern = /#(\w+)/;

// The offset of the next `name`d weekday from today (today counts).
function dayOffset(name, todayWeekday) {
  const word = name.toLowerCase();
  if (word === 'today') return 0;
  if (word === 'tomorrow') return 1;
  const target = weekdays.indexOf(word.slice(0, 3));
  return (target - todayWeekday + 7) % 7;
}

function startOf(m) {
  if (!m) return null;
  if (m[1]) return Number(m[1]) * 60 + Number(m[2]);
  const h = (Number(m[3]) % 12) + (m[4].toLowerCase() === 'pm' ? 12 : 0);
  return h * 60;
}

function lengthOf(m) {
  if (!m) return 60;
  const n = Number(m[1]);
  return m[2].toLowerCase().startsWith('h') ? n * 60 : n;
}

// `text`, today's weekday (0 Sunday), the calendars. Returns {title, day,
// start, end, place, cal, parts} where `parts` names what was read.
export function parseQuick(text, todayWeekday, calendars) {
  let rest = text;
  const take = (m) => (m ? ((rest = rest.replace(m[0], ' ')), m) : null);
  const dayM = take(rest.match(dayPattern));
  const timeM = take(rest.match(timePattern));
  const lenM = take(rest.match(lengthPattern));
  const placeM = take(rest.match(placePattern));
  const calM = take(rest.match(calendarPattern));
  const cal =
    calendars.find((c) => calM && c.name.toLowerCase().startsWith(calM[1].toLowerCase()))?.id ??
    (/\b(lunch|dinner|gym|doctor|dentist)\b/i.test(text) ? 'home' : 'work');
  const start = startOf(timeM);
  const title = rest
    .replace(/\s+/g, ' ')
    .replace(/\s+(on|at|in)\s*$/i, '')
    .trim();
  return {
    title,
    day: dayM ? dayOffset(dayM[1], todayWeekday) : 0,
    start,
    end: start == null ? null : start + lengthOf(lenM),
    place: placeM?.[1] ?? null,
    cal,
    parts: {
      day: Boolean(dayM),
      time: Boolean(timeM),
      place: Boolean(placeM),
      cal: Boolean(calM) || /\b(lunch|dinner|gym|doctor|dentist)\b/i.test(text),
    },
  };
}

export const quickDayText = (draft) =>
  draft.day === 0 ? 'Today' : draft.day === 1 ? 'Tomorrow' : weekdayOf(draft.day);

export function conflictsOf(draft, events) {
  if (draft.start == null) return [];
  return eventsOn(events, draft.day).filter((e) => !e.allDay && e.start < draft.end && draft.start < e.end);
}
