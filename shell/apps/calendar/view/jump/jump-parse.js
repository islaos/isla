// The "Go to" field's parser (English or Portuguese words, the locale's day and month names): today, tomorrow, weekdays, "15", "Nov 15", "11/20", months, "next week", "+2 weeks", "in 3 days", "-2".
.pragma library
.import "../../core/dates.js" as Dates
.import "jump-words.js" as Words
.import "jump-calc.js" as Calc

const AHEAD = new RegExp("^(?:\\+|in )?\\s*(\\d{1,3}) ?(days?|weeks?|months?|years?)$"); // i18n: not text
const BACK = new RegExp("^-\\s*(\\d{1,3}) ?(days?|weeks?|months?)?$"); // i18n: not text
const NAMED = new RegExp("^(next )?([a-z]+)$"); // i18n: not text
const SLASHED = new RegExp("^(\\d{1,2})/(\\d{1,2})(?:/(\\d{2,4}))?$");
const UNITS = { day: 1, days: 1, week: 7, weeks: 7, month: "m", months: "m", year: "y", years: "y" };

function fixed(t, today) {
    const days = { today: 0, tomorrow: 1, yesterday: -1 };
    if (days[t] !== undefined) {
        const date = Calc.addDays(today, days[t]);
        return { date, how: Calc.rel(date, today) };
    }
    // i18n: not text
    if (t === "day after tomorrow")
        return { date: Calc.addDays(today, 2), how: qsTrId("calendar.jumpParse.dayAfterTomorrow") };
    // i18n: not text
    if (t === "next week")
        return {
            date: Calc.addDays(today, 7 - ((today.getDay() - Dates.FIRST_DAY + 7) % 7)),
            how: qsTrId("calendar.jumpParse.startOfNextWeek"),
        };
    // i18n: not text
    if (t === "next month")
        return {
            date: new Date(today.getFullYear(), today.getMonth() + 1, 1),
            how: qsTrId("calendar.jumpParse.startOfNextMonth"),
        };
    return null;
}

function relative(t, today) {
    let m = t.match(AHEAD);
    if (m) {
        const n = +m[1];
        const u = UNITS[m[2]];
        const date =
            u === "m"
                ? Calc.addMonths(today, n)
                : u === "y"
                  ? Calc.addMonths(today, 12 * n)
                  : Calc.addDays(today, n * u);
        return { date, how: Calc.inUnits(n, m[2]) };
    }
    m = t.match(BACK);
    if (!m) return null;
    const n = +m[1];
    const unit = m[2] || "days";
    const u = UNITS[unit];
    return { date: u === "m" ? Calc.addMonths(today, -n) : Calc.addDays(today, -n * u), how: Calc.unitsAgo(n, unit) };
}

function named(t, today) {
    const m = t.match(NAMED);
    if (!m) return null;
    const wi = Words.weekdayIndex(m[2]);
    if (wi >= 0) {
        let n = (wi - today.getDay() + 7) % 7;
        if (n === 0 && m[1]) n = 7;
        return { date: Calc.addDays(today, n), how: Calc.rel(Calc.addDays(today, n), today) };
    }
    const mi = Words.monthIndex(m[2]);
    if (mi < 0 || m[1]) return null;
    const y = mi < today.getMonth() ? today.getFullYear() + 1 : today.getFullYear();
    return { date: new Date(y, mi, 1), how: qsTrId("calendar.jumpParse.startOfTheMonth") };
}

// A target on day `day` of month `mi`: the given year, else this year, next year when the month has passed.
function onDate(day, mi, year, today) {
    let y = year ? +year : today.getFullYear();
    if (y < 100) y += 2000;
    if (!year && mi < today.getMonth()) y++;
    const date = Calc.valid(y, mi, day);
    return date ? { date, how: Calc.rel(date, today) } : null;
}

// "15 nov 2027" -> { day, word, year }, or "nov 15, 2027" the same; null otherwise.
const DAY_FIRST = new RegExp("^(\\d{1,2})(?:st|nd|rd|th)?(?: ([a-z]+))?(?:,? (\\d{4}))?$"); // i18n: not text
const WORD_FIRST = new RegExp("^([a-z]+) (\\d{1,2})(?:st|nd|rd|th)?(?:,? (\\d{4}))?$"); // i18n: not text

function dayWords(t) {
    let m = t.match(DAY_FIRST);
    if (m) return { day: +m[1], word: m[2] || "", year: m[3] || "" };
    m = t.match(WORD_FIRST);
    return m ? { day: +m[2], word: m[1], year: m[3] || "" } : null;
}

// "15", "nov 15", "15 nov", "november 15 2027".
function dayOfMonth(t, today) {
    const p = dayWords(t);
    if (!p) return null;
    const mi = p.word ? Words.monthIndex(p.word) : today.getMonth();
    if (mi < 0) return null;
    return onDate(p.day, mi, p.word ? p.year : p.year || String(today.getFullYear()), today);
}

// "11/20" or "20/11" by the locale's short date order, with an optional year.
function slashed(t, today) {
    const m = t.match(SLASHED);
    if (!m) return null;
    const monthFirst = Words.monthFirstLocale();
    return onDate(+(monthFirst ? m[2] : m[1]), +(monthFirst ? m[1] : m[2]) - 1, m[3] || "", today);
}

// The field's hint, in the locale's date order.
function hint() {
    return qsTrId("calendar.jumpParse.15FridayNextWeek2").arg(Words.monthFirstLocale() ? "11/20" : "20/11");
}

// Where to go for `text` relative to `now`: { date, how } or null.
function parse(text, now) {
    const today = Dates.dayStart(now);
    const t = Words.typed(Dates.fold(text).trim().replace(/\s+/g, " "));
    if (!t) return null;
    return fixed(t, today) || relative(t, today) || named(t, today) || dayOfMonth(t, today) || slashed(t, today);
}
