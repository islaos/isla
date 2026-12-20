// Day math and labels the calendar app's views share, through the system locale (Qt.locale()): weeks, month grids, headers, ranges.
.pragma library
.import "../core/dates.js" as Dates

// QML Locale.FormatType values (the enum is not reachable from a JS library).
const LONG = 0;
const SHORT = 1;
const NARROW = 2;

function locale() {
    return Qt.locale();
}

function dayOf(date) {
    return Dates.dayStart(date);
}

function addDays(date, n) {
    return Dates.addDays(date, n);
}

function sameDay(a, b) {
    return !!a && !!b && Dates.sameDay(a, b);
}

function monthStart(date, offset) {
    return new Date(date.getFullYear(), date.getMonth() + (offset || 0), 1);
}

// The locale's first weekday (0 Sunday .. 6 Saturday).
function firstWeekday() {
    return locale().firstDayOfWeek % 7;
}

// Weekday indexes in the locale's order.
function weekdays() {
    const out = [];
    for (let i = 0; i < 7; i++)
        out.push((firstWeekday() + i) % 7);
    return out;
}

// "Tue" (short) or "T" (narrow) for a weekday index.
function dayName(index, narrow) {
    return locale().dayName(index, narrow ? NARROW : SHORT);
}

// The 7 days of the week holding `date`, from the locale's first weekday.
function weekOf(date) {
    const d = dayOf(date);
    const back = (d.getDay() - firstWeekday() + 7) % 7;
    const out = [];
    for (let i = 0; i < 7; i++)
        out.push(new Date(d.getFullYear(), d.getMonth(), d.getDate() - back + i));
    return out;
}

// 6 x 7 dates for the month holding `date`.
function monthGrid(date) {
    const first = weekOf(monthStart(date))[0];
    const out = [];
    for (let i = 0; i < 42; i++)
        out.push(new Date(first.getFullYear(), first.getMonth(), first.getDate() + i));
    return out;
}

function monthName(month, short) {
    return locale().monthName(month, short ? SHORT : LONG);
}

// "October 2026".
function monthTitle(date) {
    return locale().toString(date, "MMMM yyyy");
}

// "5 to 11 Oct 2026", or "28 Sep to 4 Oct 2026" across months.
function weekRange(date) {
    const wk = weekOf(date);
    const a = wk[0];
    const b = wk[6];
    const end = locale().toString(b, "d MMM yyyy");
    if (a.getMonth() === b.getMonth())
        return a.getDate() + " to " + end;
    return locale().toString(a, "d MMM") + " to " + end;
}

// "Tuesday, October 6" (the year when it is not this one).
function dateLong(date, now) {
    return locale().toString(date, now && date.getFullYear() !== now.getFullYear() ? "dddd, MMMM d, yyyy" : "dddd, MMMM d");
}

function daysBetween(from, to) {
    return Math.round((dayOf(to) - dayOf(from)) / 86400000);
}

// "Today", "Tomorrow", "Yesterday" or "".
function relDay(date, now) {
    const n = daysBetween(now, date);
    return n === 0 ? "Today" : n === 1 ? "Tomorrow" : n === -1 ? "Yesterday" : "";
}

// A day header: { bold: "Today", rest: "· Tuesday, October 6" } or { bold: "Thursday, October 8", rest: "" }.
function dayHead(date, now) {
    const rel = relDay(date, now);
    return rel ? { bold: rel, rest: "· " + dateLong(date) } : { bold: dateLong(date, now), rest: "" };
}

// The toolbar's range title: "From 6 Oct" (agenda), the week range or the month.
function chipTitle(mode, day) {
    if (mode === "agenda")
        return "From " + locale().toString(day, "d MMM");
    return mode === "week" ? weekRange(day) : monthTitle(day);
}

// An hour label for the week's gutter: "8 AM" in 12-hour locales, else "08:00".
function hourLabel(hour) {
    const twelve = /a/i.test(locale().timeFormat(SHORT));
    return locale().toString(new Date(2000, 0, 1, hour), twelve ? "h AP" : "HH:mm");
}

function minutesOf(date) {
    return date.getHours() * 60 + date.getMinutes();
}

function lengthMin(ev) {
    return Math.round((ev.end - ev.start) / 60000);
}

// The first timed event's id (else the first one's), "" when none.
function firstId(evs) {
    const ev = evs.filter(x => !x.allDay)[0] || evs[0];
    return ev ? ev.id : "";
}

// Is the event on screen in `mode` with `day` in view (the agenda shows 28 days)?
function inView(mode, day, ev) {
    const d = dayOf(ev.start);
    if (mode === "week")
        return sameDay(weekOf(day)[0], weekOf(d)[0]);
    if (mode === "month")
        return d.getMonth() === day.getMonth() && d.getFullYear() === day.getFullYear();
    return d >= day && d < addDays(day, 28);
}
