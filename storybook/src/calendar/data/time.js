// Calendar time helpers: dates from day offsets, times and dates formatted by the locale (never hand-written names), and the event lists each view needs.
import { now } from './events.js';

export const dateOf = (offset = 0) => new Date(now.year, now.month, now.day + offset);

const fmt = (options) => new Intl.DateTimeFormat('en-GB', options);
const weekdayShort = fmt({ weekday: 'short' });
const weekdayLong = fmt({ weekday: 'long' });
const dayMonth = fmt({ day: 'numeric', month: 'short' });
const monthYear = fmt({ month: 'long', year: 'numeric' });
const fullDate = fmt({ weekday: 'long', day: 'numeric', month: 'long' });

export const timeText = (minutes) =>
  `${String(Math.floor(minutes / 60)).padStart(2, '0')}:${String(minutes % 60).padStart(2, '0')}`;
export const weekdayOf = (offset) => weekdayShort.format(dateOf(offset));
export const weekdayLongOf = (offset) => weekdayLong.format(dateOf(offset));
export const dayMonthOf = (offset) => dayMonth.format(dateOf(offset));
export const monthYearOf = (offset) => monthYear.format(dateOf(offset));
export const fullDateOf = (offset) => fullDate.format(dateOf(offset));
export const dayNumberOf = (offset) => dateOf(offset).getDate();

// The offset of the Monday that starts the week holding `offset`.
export function weekStartOf(offset) {
  const weekday = (dateOf(offset).getDay() + 6) % 7;
  return offset - weekday;
}

export function rangeText(event) {
  if (event.allDay) return 'All day';
  return `${timeText(event.start)} to ${timeText(event.end)}`;
}

export function lengthText(event) {
  if (event.allDay) return 'All day';
  const m = event.end - event.start;
  const h = Math.floor(m / 60);
  if (!h) return `${m} min`;
  return m % 60 ? `${h} h ${m % 60} min` : `${h} h`;
}

export const eventsOn = (list, offset) =>
  list.filter((e) => e.day === offset).sort((a, b) => (a.allDay ? -1 : b.allDay ? 1 : a.start - b.start));

// How a start reads from now: "in 18 min", "now", "in 2 h", or null.
export function soonText(event, minutes, offset = 0) {
  if (event.allDay || event.day !== offset) return null;
  if (minutes >= event.start && minutes < event.end) return 'Now';
  const left = event.start - minutes;
  if (left <= 0) return null;
  if (left < 60) return `in ${left} min`;
  return `in ${Math.round(left / 60)} h`;
}
