// The quick add parser: "Coffee with Joana Friday 9:30 for 30 min #personal with meet" into title, day, time, length, calendar and Meet.
.pragma library
.import "../core/dates.js" as Dates

const LONG = 0;    // Locale.LongFormat
const SHORT = 1;   // Locale.ShortFormat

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
        dayFirst: /^\W*d/i.test(locale.dateFormat(SHORT))
    };
}

// "#personal" -> Personal, "#family" -> Family, "#team" -> Reservations team (writable `calendars`).
function calendarOf(tag, calendars) {
    const t = Dates.fold(tag);
    if (t.length < 3)
        return null;
    return calendars.find(c => Dates.fold(c.name).startsWith(t)) || calendars.find(c => Dates.fold(c.name).split(" ").some(w => w.startsWith(t))) || null;
}

// Cuts the first match of `re` that `accept` (optional) takes out of the sentence box `s`.
function take(s, re, accept) {
    const g = new RegExp(re.source, re.flags + "g");
    for (let m = g.exec(s.text); m; m = g.exec(s.text)) {
        if (accept && !accept(m)) {
            g.lastIndex = m.index + 1;
            continue;
        }
        s.text = s.text.slice(0, m.index) + " " + s.text.slice(m.index + m[0].length);
        return m;
    }
    return null;
}

// 12 h clock: "9pm" is 21, "12am" is 0.
function hour(h, ampm) {
    const a = (ampm || "").toLowerCase();
    if (a === "pm" && h < 12)
        return h + 12;
    if (a === "am" && h === 12)
        return 0;
    return h;
}

// Runs `rules` ({ re, accept?(m, ctx), make(m, ctx) }) in order: the first
// one that matches is cut out of the sentence and its `make` answers.
function first(s, rules, ctx) {
    for (const r of rules) {
        const m = take(s, r.re, r.accept ? x => r.accept(x, ctx) : null);
        if (m)
            return r.make(m, ctx);
    }
    return null;
}

function minutes(h, m, ampm) {
    return hour(+h, ampm) * 60 + +(m || 0);
}

// { start, min } from "from 2pm to 3:30pm", or { min } from "for 30 min" / "for 1h30".
const LENGTHS = [{
        re: /\s(?:from\s)?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?\s?(?:to|until|till|-)\s?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i,
        make: m => {
            const from = minutes(m[1], m[2], m[3] || m[6]);
            return {
                start: [Math.floor(from / 60), from % 60],
                min: Math.max(15, minutes(m[4], m[5], m[6]) - from)
            };
        }
    }];
const DURATIONS = [{
        re: /\s(?:for|lasting)\s(\d{1,2})\s?(?:(h|hr|hrs|hours?)\s?(\d{2})?|min(?:s|utes?)?)(?=\s)/i,
        make: m => m[2] ? +m[1] * 60 + +(m[3] || 0) : +m[1]
    }];

function parseLength(s, out) {
    const span = first(s, LENGTHS, null);
    if (span) {
        out.start = span.start;
        out.min = span.min;
    }
    const min = first(s, DURATIONS, null);
    if (min !== null)
        out.min = min;
}

function monthIndex(word, names) {
    const w = Dates.fold(word).replace(/\.$/, "");
    const i = names.months.indexOf(w);
    return i >= 0 ? i : names.shortMonths.indexOf(w);
}

function inMonth(ctx, month, day) {
    return new Date(ctx.base.getFullYear(), month, day);
}

// "Nov 15", "15 November", "11/20" (locale order), "the 15th".
const DATES = [{
        re: /\s(?:on\s)?([a-zà-ÿ]{3,}\.?)\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)/i,
        accept: (m, ctx) => monthIndex(m[1], ctx.names) >= 0,
        make: (m, ctx) => inMonth(ctx, monthIndex(m[1], ctx.names), +m[2])
    }, {
        re: /\s(?:on\s)?(?:the\s)?(\d{1,2})(?:st|nd|rd|th)?\s(?:of\s)?([a-zà-ÿ]{3,}\.?)(?=\s)/i,
        accept: (m, ctx) => monthIndex(m[2], ctx.names) >= 0,
        make: (m, ctx) => inMonth(ctx, monthIndex(m[2], ctx.names), +m[1])
    }, {
        re: /\s(\d{1,2})\/(\d{1,2})(?=\s)/,
        make: (m, ctx) => ctx.names.dayFirst ? inMonth(ctx, +m[2] - 1, +m[1]) : inMonth(ctx, +m[1] - 1, +m[2])
    }, {
        re: /\s(?:on\s)?the\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)|\s(\d{1,2})(?:st|nd|rd|th)(?=\s)/i,
        make: (m, ctx) => {
            const d = +(m[1] || m[2]);
            return inMonth(ctx, ctx.base.getMonth() + (d < ctx.base.getDate() ? 1 : 0), d);
        }
    }];

const RELATIVE = {
    "today": 0,
    "tonight": 0,
    "tomorrow": 1,
    "day after tomorrow": 2
};

function weekdayIndex(word, names) {
    const w = Dates.fold(word);
    const i = names.days.indexOf(w);
    return i >= 0 ? i : names.shortDays.indexOf(w);
}

// A date, then "today" / "tomorrow", then a weekday (the next one).
function parseDay(s, base, names) {
    const words = names.days.concat(names.shortDays).filter(Boolean).join("|");
    const rules = DATES.concat([{
            re: /\s(day after tomorrow|today|tonight|tomorrow)(?=\s)/i,
            make: (m, ctx) => Dates.addDays(ctx.base, RELATIVE[m[1].toLowerCase()])
        }, {
            re: new RegExp("\\s(?:on |this |next )?(" + words + ")(?=\\s)", "i"),
            make: (m, ctx) => Dates.addDays(ctx.base, (weekdayIndex(m[1], ctx.names) - ctx.base.getDay() + 7) % 7 || 7)
        }]);
    return first(s, rules, {
        base: base,
        names: names
    });
}

// A time needs "at", a colon, an "h" or am/pm: a bare number stays in the title.
const TIMES = [/\s(?:at|from)\s(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i, /\s(\d{1,2}):(\d{2})\s?(am|pm)?(?=\s)/i, /\s(\d{1,2})h(\d{2})?()(?=\s)/i, /\s(\d{1,2})()\s?(am|pm)(?=\s)/i].map(re => ({
            re: re,
            accept: m => hour(+m[1], m[3]) < 24 && +(m[2] || 0) < 60,
            make: m => [hour(+m[1], m[3]), +(m[2] || 0)]
        }));

// "#personal" -> its calendar; "with meet"; "all day".
function parseFlags(s, out, calendars) {
    const m = take(s, /\s#([A-Za-zÀ-ÿ]+)(?=\s)/i);
    if (m) {
        out.tag = m[1];
        out.calendar = calendarOf(m[1], calendars);
    }
    out.meet = !!(take(s, /\s(?:with|on|via|over) (?:google )?meet(?=\s)/i) || take(s, /\s(?:video call|meet)(?=\s)/i));
    out.allDay = !!take(s, /\s(?:all[- ]day|the whole day)(?=\s)/i);
}

// What is left is the title, capitalised, without a trailing "and" or comma.
function titleOf(text) {
    const t = text.replace(/\s+/g, " ").trim().replace(/\s(?:and|,)$/i, "");
    return t.charAt(0).toUpperCase() + t.slice(1);
}

// { title, day: Date | null, start: [h, m] | null, min, allDay, tag, calendar, meet }.
function parse(text, now, calendars, names) {
    const base = Dates.dayStart(now);
    const s = {
        text: " " + (text || "") + " "
    };
    const out = {
        title: "",
        day: null,
        start: null,
        min: 60,
        allDay: false,
        tag: "",
        calendar: null,
        meet: false
    };
    parseFlags(s, out, calendars);
    parseLength(s, out);
    out.day = parseDay(s, base, names);
    out.start = out.start || first(s, TIMES, null);
    if (out.start && !out.day)
        out.day = base;
    if (out.allDay)
        out.start = null;
    out.title = titleOf(s.text);
    return out;
}

// { start, end, allDay } of a parse, or null when the day or the time is missing.
function range(q) {
    if (!q.day)
        return null;
    if (q.allDay)
        return {
            start: Dates.dayStart(q.day),
            end: Dates.addDays(Dates.dayStart(q.day), 1),
            allDay: true
        };
    if (!q.start)
        return null;
    const start = new Date(q.day.getFullYear(), q.day.getMonth(), q.day.getDate(), q.start[0], q.start[1]);
    return {
        start: start,
        end: new Date(start.getTime() + q.min * 60000),
        allDay: false
    };
}
