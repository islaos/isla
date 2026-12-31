// Day math and labels the calendar app's views share, through the system locale (Qt.locale()): weeks, month grids, headers, ranges.
.pragma library
.import "../core/dates.js" as Dates

// QML Locale.FormatType values (the enum is not reachable from a JS library).
const LONG = 0;
const SHORT = 1;
const NARROW = 2;

function locale() {
    return Dates.loc();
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
    return Dates.FIRST_DAY;
}

// Weekday indexes in the locale's order.
function weekdays() {
    const out = [];
    for (let i = 0; i < 7; i++) out.push((firstWeekday() + i) % 7);
    return out;
}

// "Tue" (short) or "T" (narrow) for a weekday index.
function dayName(index, narrow) {
    return Dates.cap(locale().dayName(index, narrow ? NARROW : SHORT));
}

// The 7 days of the week holding `date`, from the locale's first weekday.
function weekOf(date) {
    const d = dayOf(date);
    const back = (d.getDay() - firstWeekday() + 7) % 7;
    const out = [];
    for (let i = 0; i < 7; i++) out.push(new Date(d.getFullYear(), d.getMonth(), d.getDate() - back + i));
    return out;
}

// 6 x 7 dates for the month holding `date`.
function monthGrid(date) {
    const first = weekOf(monthStart(date))[0];
    const out = [];
    for (let i = 0; i < 42; i++) out.push(new Date(first.getFullYear(), first.getMonth(), first.getDate() + i));
    return out;
}

function monthName(month, short) {
    return Dates.cap(locale().monthName(month, short ? SHORT : LONG));
}

// "October 2026".
function monthTitle(date) {
    return Dates.monthTitle(date);
}

// "6 Oct".
const dayMonth = (date) => locale().toString(date, qsTrId("calendar.calendarDays.dMmm"));

// "5 to 11 Oct 2026", or "28 Sep to 4 Oct 2026" across months.
function weekRange(date) {
    const { 0: a, 6: b } = weekOf(date);
    const end = locale().toString(b, qsTrId("calendar.calendarDays.dMmmYyyy"));
    const start = a.getMonth() === b.getMonth() ? a.getDate() : dayMonth(a);
    return qsTrId("calendar.calendarDays.to").arg(start).arg(end);
}

// "Tuesday, October 6" (the year when it is not this one).
function dateLong(date, now) {
    if (!now || date.getFullYear() === now.getFullYear()) return Dates.dateLong(date);
    return Dates.cap(locale().toString(date, qsTrId("calendar.calendarDays.ddddMmmmDYyyy")));
}

function daysBetween(from, to) {
    return Math.round((dayOf(to) - dayOf(from)) / 86400000);
}

// "Today", "Tomorrow", "Yesterday" or "".
function relDay(date, now) {
    const n = daysBetween(now, date);
    if (n === 0) return qsTrId("calendar.calendarDays.today");
    if (n === 1) return qsTrId("calendar.calendarDays.tomorrow");
    return n === -1 ? qsTrId("calendar.calendarDays.yesterday") : "";
}

// A day header: { bold: "Today", rest: "· Tuesday, October 6" } or { bold: "Thursday, October 8", rest: "" }.
function dayHead(date, now) {
    const rel = relDay(date, now);
    if (!rel) return { bold: dateLong(date, now), rest: "" };
    return { bold: rel, rest: "· " + locale().toString(date, qsTrId("calendar.calendarDays.ddddMmmmD")) };
}

// The toolbar's range title: "From 6 Oct" (agenda), the week range or the month.
function chipTitle(mode, day) {
    if (mode === "agenda") return qsTrId("calendar.calendarDays.from").arg(dayMonth(day));
    return mode === "week" ? weekRange(day) : monthTitle(day);
}

// An hour label for the week's gutter: "8 AM" in 12-hour locales, else "08:00".
function hourLabel(hour) {
    const twelve = /a/i.test(locale().timeFormat(SHORT));
    return locale().toString(new Date(2000, 0, 1, hour), twelve ? "h AP" : "HH:mm"); // i18n: not text
}

function minutesOf(date) {
    return date.getHours() * 60 + date.getMinutes();
}

function lengthMin(ev) {
    return Math.round((ev.end - ev.start) / 60000);
}

// The first timed event's id (else the first one's), "" when none.
function firstId(evs) {
    const ev = evs.filter((x) => !x.allDay)[0] || evs[0];
    return ev ? ev.id : "";
}

// Is the event on screen in `mode` with `day` in view (the agenda shows 28 days)?
function inView(mode, day, ev) {
    const d = dayOf(ev.start);
    if (mode === "week") return sameDay(weekOf(day)[0], weekOf(d)[0]);
    if (mode === "month") return d.getMonth() === day.getMonth() && d.getFullYear() === day.getFullYear();
    return d >= day && d < addDays(day, 28);
}
