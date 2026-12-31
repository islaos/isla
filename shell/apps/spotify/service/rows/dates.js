// Day and month names of Spotify's lists, in the interface's language.
.pragma library
.import "../../../../services/i18n/locale.js" as Lang

const DAY = QT_TRID_NOOP("spotify.dates.mmmD");
const MONTH = QT_TRID_NOOP("spotify.dates.mmmYyyy");
const WEEKDAY = QT_TRID_NOOP("spotify.dates.dddd");

function code() {
    return qsTrId("spotify.dates.en");
}

function english(date, pattern) {
    return Qt.formatDate(date, qsTrId("en:" + pattern));
}

// `format` is one of the three above; English keeps Qt's own names.
function format(date, pattern) {
    if (code() === "en") return english(date, pattern);
    const text = Lang.chosen().toString(date, qsTrId(pattern));
    return pattern === WEEKDAY ? text.charAt(0).toUpperCase() + text.slice(1) : text;
}

// A release date as "Oct 2" (day precision), "Oct 2026" (month) or "2026".
// `translated` false gives the English that rows keep for logic.
function short(release, translated) {
    const parts = (release || "").split("-");
    if (parts.length < 2) return parts[0];
    const date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2] || 1));
    const pattern = parts.length === 3 ? DAY : MONTH;
    return translated ? format(date, pattern) : english(date, pattern);
}

function weekday(time, translated) {
    const date = new Date(time);
    return translated ? format(date, WEEKDAY) : english(date, WEEKDAY);
}
