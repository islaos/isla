// The quick add parser: "Coffee with Joana Friday 9:30 for 30 min #personal with meet" into title, day, time, length, calendar and Meet.
.pragma library
.import "../../../core/dates.js" as Dates
.import "quick-rules.js" as Rules
.import "quick-day.js" as Day
.import "quick-time.js" as Time
.import "quick-pt.js" as Pt

const LONG = 0; // Locale.LongFormat
const SHORT = 1; // Locale.ShortFormat

// `count` names of each locale, folded, one locale after the other.
function named(locales, method, count, form) {
    return locales.flatMap((locale) =>
        Array.from({ length: count }, (_, i) => Dates.fold(locale[method](i, form)).replace(/\.$/, ""))
    );
}

// The locale's words (Qt.locale()), folded:
// { days: [7 long, Sunday first], shortDays, months: [12 long], shortMonths, dayFirst }.
// Portuguese holds the English ones after its own: both are read.
function localeNames(locale) {
    const pt = String(locale.name).startsWith("pt");
    const locales = pt ? [locale, Qt.locale("en_US")] : [locale]; // i18n: not text
    return {
        days: named(locales, "dayName", 7, LONG), // i18n: not text
        shortDays: named(locales, "dayName", 7, SHORT), // i18n: not text
        months: named(locales, "monthName", 12, LONG), // i18n: not text
        shortMonths: named(locales, "monthName", 12, SHORT), // i18n: not text
        dayFirst: /^\W*d/i.test(locale.dateFormat(SHORT)),
        pt: pt,
    };
}

const MEET = [/\s(?:with|on|via|over) (?:google )?meet(?=\s)/i, /\s(?:video call|meet)(?=\s)/i];
const TAG = /\s#([A-Za-zÀ-ÿ]+)(?=\s)/i;
const ALL_DAY = /\s(?:all[- ]day|the whole day)(?=\s)/i;

// "#personal" -> its calendar; "with meet"; "all day".
function parseFlags(s, out, calendars) {
    const m = Rules.take(s, TAG);
    if (m) {
        out.tag = m[1];
        out.calendar = Rules.calendarOf(m[1], calendars);
    }
    const found = MEET.map((re) => Rules.take(s, re));
    out.meet = found.some(Boolean) || out.meet;
    out.allDay = !!Rules.take(s, ALL_DAY) || out.allDay;
}

// What is left is the title, capitalised, without a trailing "and" or comma.
function titleOf(text, pt) {
    const t = text
        .replace(/\s+/g, " ")
        .trim()
        .replace(pt ? /\s(?:and|e|,)$/i : /\s(?:and|,)$/i, "");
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
    if (names.pt) Pt.parse(s, out);
    parseFlags(s, out, calendars);
    Time.parseLength(s, out);
    out.day = Day.parseDay(s, base, names);
    out.start = out.start || Rules.first(s, names.pt ? Pt.TIMES.concat(Time.TIMES) : Time.TIMES, null);
    if (out.start && !out.day) out.day = base;
    if (out.allDay) out.start = null;
    out.title = titleOf(s.text, names.pt);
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
