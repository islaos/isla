// The "Go to" parser's locale words: weekday and month names, and the short date order.
.pragma library
.import "../../core/dates.js" as Dates

// QML Locale.FormatType values (the enum is not reachable from a JS library).
const LONG = 0;
const SHORT = 1;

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

function monthFirstLocale() {
    const f = Qt.locale().dateFormat(SHORT).toLowerCase();
    return f.indexOf("m") < f.indexOf("d");
}
