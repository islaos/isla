// The quick add parser: "Coffee with Joana Friday 9:30 for 30 min #personal with meet" into title, day, time, length, calendar and Meet.
.pragma library
.import "../../../core/dates.js" as Dates
.import "quick-rules.js" as Rules
.import "quick-day.js" as Day
.import "quick-time.js" as Time

const LONG = 0; // Locale.LongFormat
const SHORT = 1; // Locale.ShortFormat

// The locale's words (Qt.locale()), folded:
// { days: [7 long, Sunday first], shortDays, months: [12 long], shortMonths, dayFirst }.
function localeNames(locale) {
    const days = [];
    const shortDays = [];
    const months = [];
    const shortMonths = [];
    for (let i = 0; i < 7; i++) {
        days.push(Dates.fold(locale.dayName(i, LONG)));
        shortDays.push(Dates.fold(locale.dayName(i, SHORT)).replace(/\.$/, ""));
    }
    for (let i = 0; i < 12; i++) {
        months.push(Dates.fold(locale.monthName(i, LONG)));
        shortMonths.push(Dates.fold(locale.monthName(i, SHORT)).replace(/\.$/, ""));
    }
    return {
        days: days,
        shortDays: shortDays,
        months: months,
        shortMonths: shortMonths,
        dayFirst: /^\W*d/i.test(locale.dateFormat(SHORT)),
    };
}

// "#personal" -> Personal, "#family" -> Family, "#team" -> Reservations team (writable `calendars`).
function calendarOf(tag, calendars) {
    const t = Dates.fold(tag);
    if (t.length < 3) return null;
    return (
        calendars.find((c) => Dates.fold(c.name).startsWith(t)) ||
        calendars.find((c) =>
            Dates.fold(c.name)
                .split(" ")
                .some((w) => w.startsWith(t))
        ) ||
        null
    );
}

const MEET = [/\s(?:with|on|via|over) (?:google )?meet(?=\s)/i, /\s(?:video call|meet)(?=\s)/i];
const TAG = /\s#([A-Za-zÀ-ÿ]+)(?=\s)/i;
const ALL_DAY = /\s(?:all[- ]day|the whole day)(?=\s)/i;

// "#personal" -> its calendar; "with meet"; "all day".
function parseFlags(s, out, calendars) {
    const m = Rules.take(s, TAG);
    if (m) {
        out.tag = m[1];
        out.calendar = calendarOf(m[1], calendars);
    }
    const found = MEET.map((re) => Rules.take(s, re));
    out.meet = found.some(Boolean);
    out.allDay = !!Rules.take(s, ALL_DAY);
}

// What is left is the title, capitalised, without a trailing "and" or comma.
function titleOf(text) {
    const t = text
        .replace(/\s+/g, " ")
        .trim()
        .replace(/\s(?:and|,)$/i, "");
    return t.charAt(0).toUpperCase() + t.slice(1);
}

// { title, day: Date | null, start: [h, m] | null, min, allDay, tag, calendar, meet }.
function parse(text, now, calendars, names) {
    const base = Dates.dayStart(now);
    const s = {
        text: " " + (text || "") + " ",
    };
    const out = {
        title: "",
        day: null,
        start: null,
        min: 60,
        allDay: false,
        tag: "",
        calendar: null,
        meet: false,
    };
    parseFlags(s, out, calendars);
    Time.parseLength(s, out);
    out.day = Day.parseDay(s, base, names);
    out.start = out.start || Rules.first(s, Time.TIMES, null);
    if (out.start && !out.day) out.day = base;
    if (out.allDay) out.start = null;
    out.title = titleOf(s.text);
    return out;
}

// { start, end, allDay } of a parse, or null when the day or the time is missing.
function range(q) {
    if (!q.day) return null;
    if (q.allDay)
        return {
            start: Dates.dayStart(q.day),
            end: Dates.addDays(Dates.dayStart(q.day), 1),
            allDay: true,
        };
    if (!q.start) return null;
    const start = new Date(q.day.getFullYear(), q.day.getMonth(), q.day.getDate(), q.start[0], q.start[1]);
    return {
        start: start,
        end: new Date(start.getTime() + q.min * 60000),
        allDay: false,
    };
}
