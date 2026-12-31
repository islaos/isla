// The "Go to" parser's locale words: weekday and month names, and the short date order.
.pragma library
.import "../../core/dates.js" as Dates
.import "jump-pt.js" as Pt

// QML Locale.FormatType values (the enum is not reachable from a JS library).
const LONG = 0;
const SHORT = 1;

function names(count, get) {
    return Array.from({ length: count }, (_, i) => get(i));
}

// What was typed, its Portuguese words read as English ones when the language is Portuguese.
function typed(text) {
    return Dates.loc().name.startsWith("pt") ? Pt.english(text) : text;
}

// Where `word` is among `count` names: the locale's, then the English ones, as Portuguese reads both.
function indexIn(word, method, count) {
    const match = (loc) => {
        const long = names(count, (i) => Dates.fold(loc[method](i, LONG)));
        const short = names(count, (i) => Dates.fold(loc[method](i, SHORT)).replace(".", ""));
        return long.findIndex((n, i) => word === n || word === short[i] || (word.length >= 3 && n.startsWith(word)));
    };
    const own = match(Dates.loc());
    return own >= 0 || !Dates.loc().name.startsWith("pt") ? own : match(Qt.locale("en_US")); // i18n: not text
}

function weekdayIndex(word) {
    return indexIn(word, "dayName", 7); // i18n: not text
}

function monthIndex(word) {
    return indexIn(word, "monthName", 12); // i18n: not text
}

function monthFirstLocale() {
    const f = Dates.loc().dateFormat(SHORT).toLowerCase();
    return f.indexOf("m") < f.indexOf("d");
}
