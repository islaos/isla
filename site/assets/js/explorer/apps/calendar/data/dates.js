// Calendar's day math and words (core/dates.js, calendar-days.js): times, lengths, "in 8 min", weeks from Sunday, month grids, headers.
(function () {
  'use strict';

  const MIN = 60000;
  const DAY = 86400000;
  const WD = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  const pad = (n) => String(n).padStart(2, '0');

  const dayStart = (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate());
  const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
  const sameDay = (a, b) => !!a && !!b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
  const monthStart = (d, offset) => new Date(d.getFullYear(), d.getMonth() + (offset || 0), 1);
  const minutesOf = (d) => d.getHours() * 60 + d.getMinutes();
  const lengthMin = (ev) => Math.round((ev.end - ev.start) / MIN);
  const daysBetween = (from, to) => Math.round((dayStart(to) - dayStart(from)) / DAY);

  // "09:50"; the explorer's clock is the 24 hour one the rest of the page shows.
  const hm = (d) => pad(new Date(d).getHours()) + ':' + pad(new Date(d).getMinutes());

  // "45 min", "1h", "1h 30m".
  function dur(minutes) {
    const m = Math.round(minutes);
    if (m < 60) return m + ' min';
    const h = Math.floor(m / 60);
    return m % 60 ? h + 'h ' + (m % 60) + 'm' : h + 'h';
  }
  // "in 8 min", "in 1h 30m", "now", "3 min ago".
  function rel(ms) {
    const min = Math.round(ms / MIN);
    if (Math.abs(min) < 1) return 'now';
    const a = Math.abs(min);
    const t = a < 60 ? a + ' min' : dur(a);
    return min > 0 ? 'in ' + t : t + ' ago';
  }
  const span = (e) => (e.allDay ? 'All day' : hm(e.start) + ' to ' + hm(e.end));

  const dayName = (i, long) => (long ? WD[i] : WD[i].slice(0, 3));
  const monthName = (i, short) => (short ? MONTHS[i].slice(0, 3) : MONTHS[i]);

  // The 7 days of the week holding `date`, from Sunday.
  function weekOf(date) {
    const d = dayStart(date);
    return Array.from({ length: 7 }, (_, i) => addDays(d, i - d.getDay()));
  }
  // 6 x 7 dates for the month holding `date`.
  function monthGrid(date) {
    const first = weekOf(monthStart(date))[0];
    return Array.from({ length: 42 }, (_, i) => addDays(first, i));
  }
  const monthTitle = (d) => MONTHS[d.getMonth()] + ' ' + d.getFullYear();
  // "October 4 - 10, 2026", or "Sep 27 - Oct 3, 2026" across months.
  function weekRange(date) {
    const wk = weekOf(date);
    const a = wk[0];
    const b = wk[6];
    if (a.getMonth() === b.getMonth()) return monthName(a.getMonth()) + ' ' + a.getDate() + ' - ' + b.getDate() + ', ' + b.getFullYear();
    return monthName(a.getMonth(), true) + ' ' + a.getDate() + ' - ' + monthName(b.getMonth(), true) + ' ' + b.getDate() + ', ' + b.getFullYear();
  }
  const chipTitle = (mode, day) => (mode === 'week' ? weekRange(day) : monthTitle(day));

  // "Tuesday, October 6" (the year when it is not this one).
  function dateLong(date, now) {
    const s = WD[date.getDay()] + ', ' + MONTHS[date.getMonth()] + ' ' + date.getDate();
    return now && date.getFullYear() !== now.getFullYear() ? s + ', ' + date.getFullYear() : s;
  }
  // "Thu, Oct 8".
  const dateShort = (d) => dayName(d.getDay()) + ', ' + monthName(d.getMonth(), true) + ' ' + d.getDate();
  function relDay(date, now) {
    const n = daysBetween(now, date);
    return n === 0 ? 'Today' : n === 1 ? 'Tomorrow' : n === -1 ? 'Yesterday' : '';
  }
  // "Today", "Tomorrow" or "Thursday, October 8".
  const dayLabel = (date, now) => relDay(date, now) || dateLong(date, now);
  // A day header: { bold: "Today", rest: "· Tuesday, October 6" }.
  function dayHead(date, now) {
    const r = relDay(date, now);
    return r ? { bold: r, rest: '· ' + dateLong(date) } : { bold: dateLong(date, now), rest: '' };
  }
  const hourLabel = (hour) => pad(hour) + ':00';
  const first = (name) => String(name || '').split(' ')[0];
  // A title's short form ("Design review" from "Design review: onboarding").
  const short = (title) => String(title || '').split(/ · |: |, /)[0];

  const RSVP_LABEL = { accepted: 'Yes', tentative: 'Maybe', declined: 'No', needsAction: 'No response' };

  window.IslaParts.calDates = {
    MIN, DAY, RSVP_LABEL, dayStart, addDays, sameDay, monthStart, minutesOf, lengthMin, daysBetween, hm, dur, rel, span,
    dayName, monthName, weekOf, monthGrid, monthTitle, weekRange, chipTitle, dateLong, dateShort, dayLabel, dayHead,
    hourLabel, first, short,
  };
})();
