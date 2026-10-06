// The "Go to" field's parser (English, the locale's day and month names): today, tomorrow, weekdays, "15", "Nov 15", "11/20", months, "next week", "+2 weeks", "in 3 days", "-2".
.pragma library
.import "../../core/dates.js" as Dates

// QML Locale.FormatType values (the enum is not reachable from a JS library).
const LONG = 0;
const SHORT = 1;

const AHEAD = new RegExp("^(?:\\+|in )?\\s*(\\d{1,3}) ?(days?|weeks?|months?|years?)$");
const BACK = new RegExp("^-\\s*(\\d{1,3}) ?(days?|weeks?|months?)?$");
const NAMED = new RegExp("^(next )?([a-z]+)$");
const SLASHED = new RegExp("^(\\d{1,2})/(\\d{1,2})(?:/(\\d{2,4}))?$");
const UNITS = { day: 1, days: 1, week: 7, weeks: 7, month: "m", months: "m", year: "y", years: "y" };

function names(get) {
    const out = [];
    for (let i = 0; i < 12; i++)
        out.push(get(i));
    return out;
}

function weekdayIndex(word) {
    const loc = Qt.locale();
    for (let i = 0; i < 7; i++) {
        const long = Dates.fold(loc.dayName(i, LONG));
        const short = Dates.fold(loc.dayName(i, SHORT)).replace(".", "");
        if (word === long || word === short || (word.length >= 3 && long.startsWith(word)))
            return i;
    }
    return -1;
}

function monthIndex(word) {
    const loc = Qt.locale();
    const long = names(i => Dates.fold(loc.monthName(i, LONG)));
    const short = names(i => Dates.fold(loc.monthName(i, SHORT)).replace(".", ""));
    return long.findIndex((m, i) => word === m || word === short[i] || (word.length >= 3 && m.startsWith(word)));
}

function addDays(d, n) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
}

function addMonths(d, n) {
    const last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate();
    return new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last));
}

function valid(y, m, d) {
    const x = new Date(y, m, d);
    return x.getMonth() === ((m % 12) + 12) % 12 && x.getDate() === d ? x : null;
}

// "today", "tomorrow", "in 3 days", "2 days ago".
function rel(date, today) {
    const n = Math.round((date - today) / 86400000);
    if (n === 0)
        return "today";
    if (n === 1)
        return "tomorrow";
    if (n === -1)
        return "yesterday";
    return n > 0 ? "in " + n + " days" : -n + " days ago";
}

function plural(n, unit) {
    const one = unit.replace(/s$/, "");
    return n + " " + (n === 1 ? one : one + "s");
}

function fixed(t, today) {
    const words = {
        today: [0, "today"],
        tomorrow: [1, "tomorrow"],
        yesterday: [-1, "yesterday"],
        "day after tomorrow": [2, "day after tomorrow"]
    };
    if (words[t])
        return { date: addDays(today, words[t][0]), how: words[t][1] };
    if (t === "next week")
        return { date: addDays(today, 7 - (today.getDay() - Qt.locale().firstDayOfWeek % 7 + 7) % 7), how: "start of next week" };
    if (t === "next month")
        return { date: new Date(today.getFullYear(), today.getMonth() + 1, 1), how: "start of next month" };
    return null;
}

function relative(t, today) {
    let m = t.match(AHEAD);
    if (m) {
        const n = +m[1];
        const u = UNITS[m[2]];
        const date = u === "m" ? addMonths(today, n) : u === "y" ? addMonths(today, 12 * n) : addDays(today, n * u);
        return { date, how: "in " + plural(n, m[2]) };
    }
    m = t.match(BACK);
    if (!m)
        return null;
    const n = +m[1];
    const unit = m[2] || "days";
    const u = UNITS[unit];
    return { date: u === "m" ? addMonths(today, -n) : addDays(today, -n * u), how: plural(n, unit) + " ago" };
}

function named(t, today) {
    const m = t.match(NAMED);
    if (!m)
        return null;
    const wi = weekdayIndex(m[2]);
    if (wi >= 0) {
        let n = (wi - today.getDay() + 7) % 7;
        if (n === 0 && m[1])
            n = 7;
        return { date: addDays(today, n), how: rel(addDays(today, n), today) };
    }
    const mi = monthIndex(m[2]);
    if (mi < 0 || m[1])
        return null;
    const y = mi < today.getMonth() ? today.getFullYear() + 1 : today.getFullYear();
    return { date: new Date(y, mi, 1), how: "start of the month" };
}

// A target on day `day` of month `mi`: the given year, else this year, next year when the month has passed.
function onDate(day, mi, year, today) {
    let y = year ? +year : today.getFullYear();
    if (y < 100)
        y += 2000;
    if (!year && mi < today.getMonth())
        y++;
    const date = valid(y, mi, day);
    return date ? { date, how: rel(date, today) } : null;
}

// "15 nov 2027" -> { day, word, year }, or "nov 15, 2027" the same; null otherwise.
const DAY_FIRST = new RegExp("^(\\d{1,2})(?:st|nd|rd|th)?(?: ([a-z]+))?(?:,? (\\d{4}))?$");
const WORD_FIRST = new RegExp("^([a-z]+) (\\d{1,2})(?:st|nd|rd|th)?(?:,? (\\d{4}))?$");

function dayWords(t) {
    let m = t.match(DAY_FIRST);
    if (m)
        return { day: +m[1], word: m[2] || "", year: m[3] || "" };
    m = t.match(WORD_FIRST);
    return m ? { day: +m[2], word: m[1], year: m[3] || "" } : null;
}

// "15", "nov 15", "15 nov", "november 15 2027".
function dayOfMonth(t, today) {
    const p = dayWords(t);
    if (!p)
        return null;
    const mi = p.word ? monthIndex(p.word) : today.getMonth();
    if (mi < 0)
        return null;
    return onDate(p.day, mi, p.word ? p.year : p.year || String(today.getFullYear()), today);
}

// "11/20" or "20/11" by the locale's short date order, with an optional year.
function slashed(t, today) {
    const m = t.match(SLASHED);
    if (!m)
        return null;
    const monthFirst = monthFirstLocale();
    return onDate(+(monthFirst ? m[2] : m[1]), +(monthFirst ? m[1] : m[2]) - 1, m[3] || "", today);
}

function monthFirstLocale() {
    const f = Qt.locale().dateFormat(SHORT).toLowerCase();
    return f.indexOf("m") < f.indexOf("d");
}

// The field's hint, in the locale's date order.
function hint() {
    return "15, friday, " + (monthFirstLocale() ? "11/20" : "20/11") + ", next week, +2 weeks";
}

// Where to go for `text` relative to `now`: { date, how } or null.
function parse(text, now) {
    const today = Dates.dayStart(now);
    const t = Dates.fold(text).trim().replace(/\s+/g, " ");
    if (!t)
        return null;
    return fixed(t, today) || relative(t, today) || named(t, today) || dayOfMonth(t, today) || slashed(t, today);
}
