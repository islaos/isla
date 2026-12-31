// Day and month names of Spotify's lists, in the interface's language.
.pragma library
.import "../../../../services/i18n/locale.js" as Lang

const DAY = QT_TR_NOOP("MMM d");
const MONTH = QT_TR_NOOP("MMM yyyy");
const WEEKDAY = QT_TR_NOOP("dddd");

function code() {
    return qsTr("en", "locale code for day and month names");
}

// `format` is one of the three above; English keeps Qt's own names.
function format(date, pattern) {
    if (code() === "en") return Qt.formatDate(date, pattern);
    const text = Lang.chosen().toString(date, qsTr(pattern));
    return pattern === WEEKDAY ? text.charAt(0).toUpperCase() + text.slice(1) : text;
}

// A release date as "Oct 2" (day precision), "Oct 2026" (month) or "2026".
// `translated` false gives the English that rows keep for logic.
function short(release, translated) {
    const parts = (release || "").split("-");
    if (parts.length < 2) return parts[0];
    const date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2] || 1));
    const pattern = parts.length === 3 ? DAY : MONTH;
    return translated ? format(date, pattern) : Qt.formatDate(date, pattern);
}

function weekday(time, translated) {
    const date = new Date(time);
    return translated ? format(date, WEEKDAY) : Qt.formatDate(date, WEEKDAY);
}
