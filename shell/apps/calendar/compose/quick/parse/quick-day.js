// The quick add parser's day rules: "Nov 15", "11/20", "the 15th", "tomorrow", "next Friday".
.pragma library
.import "../../../core/dates.js" as Dates
.import "quick-rules.js" as Rules
.import "quick-pt.js" as Pt

function monthIndex(word, names) {
    const w = Dates.fold(word).replace(/\.$/, "");
    const i = names.months.indexOf(w);
    return i >= 0 ? i % 12 : names.shortMonths.indexOf(w) % 12;
}

function inMonth(ctx, month, day) {
    return new Date(ctx.base.getFullYear(), month, day);
}

// "Nov 15", "15 November", "11/20" (locale order), "the 15th".
const DATES = [
    {
        re: /\s(?:on\s)?([a-zà-ÿ]{3,}\.?)\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)/i,
        accept: (m, ctx) => monthIndex(m[1], ctx.names) >= 0,
        make: (m, ctx) => inMonth(ctx, monthIndex(m[1], ctx.names), +m[2]),
    },
    {
        re: /\s(?:on\s)?(?:the\s)?(\d{1,2})(?:st|nd|rd|th)?\s(?:of\s)?([a-zà-ÿ]{3,}\.?)(?=\s)/i,
        accept: (m, ctx) => monthIndex(m[2], ctx.names) >= 0,
        make: (m, ctx) => inMonth(ctx, monthIndex(m[2], ctx.names), +m[1]),
    },
    {
        re: /\s(\d{1,2})\/(\d{1,2})(?=\s)/,
        make: (m, ctx) => (ctx.names.dayFirst ? inMonth(ctx, +m[2] - 1, +m[1]) : inMonth(ctx, +m[1] - 1, +m[2])),
    },
    {
        re: /\s(?:on\s)?the\s(\d{1,2})(?:st|nd|rd|th)?(?=\s)|\s(\d{1,2})(?:st|nd|rd|th)(?=\s)/i,
        make: (m, ctx) => {
            const d = +(m[1] || m[2]);
            return inMonth(ctx, ctx.base.getMonth() + (d < ctx.base.getDate() ? 1 : 0), d);
        },
    },
];

const RELATIVE = {
    today: 0,
    tonight: 0,
    tomorrow: 1,
    "day after tomorrow": 2, // i18n: not text
};

function weekdayIndex(word, names) {
    const w = Dates.fold(word);
    const i = names.days.indexOf(w);
    return i >= 0 ? i % 7 : names.shortDays.indexOf(w) % 7;
}

// A date, then "today" / "tomorrow", then a weekday (the next one).
function parseDay(s, base, names) {
    const words = names.days.concat(names.shortDays).filter(Boolean).join("|");
    const own = names.pt ? Pt.days(names) : [];
    const rules = own.concat(DATES, [
        {
            re: /\s(day after tomorrow|today|tonight|tomorrow)(?=\s)/i,
            make: (m, ctx) => Dates.addDays(ctx.base, RELATIVE[m[1].toLowerCase()]),
        },
        {
            re: new RegExp("\\s(?:on |this |next )?(" + words + ")(?=\\s)", "i"), // i18n: not text
            make: (m, ctx) => Dates.addDays(ctx.base, (weekdayIndex(m[1], ctx.names) - ctx.base.getDay() + 7) % 7 || 7),
        },
    ]);
    return Rules.first(s, rules, {
        base: base,
        names: names,
    });
}
