// Date and time words for the calendar in the system locale (Qt.locale()): times, "in 8 min", "1h 30m", "Thursday, October 8", day math.
.pragma library
.import "../../../services/i18n/locale.js" as Lang

const MIN = 60000;
const DAY = 86400000;
// Qt's Locale.FormatType values (the QML enum is not visible here).
const LONG = 0;
const SHORT = 1;
const NARROW = 2;

// The chosen language's, else the system's.
function loc() {
    return Lang.chosen();
}

// The first day of the week (0 Sunday ... 6 Saturday), from the locale.
const FIRST_DAY = Qt.locale().firstDayOfWeek % 7;
function rsvpLabel(response) {
    const labels = { accepted: qsTr("Yes"), tentative: qsTr("Maybe"), declined: qsTr("No") };
    return response === "needsAction" ? qsTr("No response") : labels[response];
}

// 0 is Sunday.
function weekdayName(day) {
    return loc().dayName(day, LONG);
}

function dayLetter(day) {
    return loc().dayName(day, NARROW);
}

function cap(s) {
    return s.charAt(0).toUpperCase() + s.slice(1);
}

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

// The time in the locale's short format: "09:50" or "9:50 AM".
function hm(date) {
    return loc().toString(new Date(date), loc().timeFormat(SHORT));
}

// The time without ":00" where the locale allows: "9h" is "9:00" here.
function hmShort(date) {
    return hm(date);
}

// A duration in minutes: "45 min", "1h", "1h 30m".
function dur(minutes) {
    const m = Math.round(minutes);
    if (m < 60) return qsTr("%1 min").arg(m);
    const h = Math.floor(m / 60);
    return m % 60
        ? qsTr("%1h %2m")
              .arg(h)
              .arg(m % 60)
        : qsTr("%1h").arg(h);
}

// "All day" or "09:00 to 10:00".
function span(e) {
    return e.allDay ? qsTr("All day") : qsTr("%1 to %2").arg(hm(e.start)).arg(hm(e.end));
}

// A lead in ms as words: "in 8 min", "in 1h 30m", "now", "3 min ago".
function rel(ms) {
    const min = Math.round(ms / MIN);
    if (Math.abs(min) < 1) return qsTr("now");
    const a = Math.abs(min);
    const t = dur(a);
    return min > 0 ? qsTr("in %1").arg(t) : qsTr("%1 ago").arg(t);
}

// "m:ss" (or "h:mm:ss") of a span in ms.
function clock(ms) {
    const s = Math.max(0, Math.ceil(ms / 1000));
    const h = Math.floor(s / 3600);
    const m = Math.floor((s % 3600) / 60);
    return h ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
}

// "Thursday, October 8".
function dateLong(date) {
    return cap(loc().toString(new Date(date), qsTr("dddd, MMMM d")));
}

// "Wed, Oct 7".
function dateShort(date) {
    return cap(loc().toString(new Date(date), qsTr("ddd, MMM d")));
}

// "October 2026".
function monthTitle(date) {
    return cap(loc().toString(new Date(date), qsTr("MMMM yyyy")));
}

// "Today", "Tomorrow", "Yesterday", or "Thursday, October 8".
function dayLabel(date, today) {
    const diff = Math.round((dayStart(date) - dayStart(today)) / DAY);
    if (diff === 0) return qsTr("Today");
    if (diff === 1) return qsTr("Tomorrow");
    if (diff === -1) return qsTr("Yesterday");
    return dateLong(date);
}

// "CD" from "Camila Duarte".
function initials(name) {
    return String(name || "")
        .split(" ")
        .filter(Boolean)
        .slice(0, 2)
        .map((w) => w[0])
        .join("")
        .toUpperCase();
}

// A stable hue (0 to 359) for a name: avatar tints.
function hueOf(name) {
    let x = 0;
    for (const ch of String(name || "")) x = (x * 31 + ch.charCodeAt(0)) % 360;
    return x;
}

// A short title for tight places: "Daily", "Refinement", "1:1 with Renata".
function short(title) {
    return String(title || "").split(/ · |: |, /)[0];
}

function first(name) {
    return String(name || "").split(" ")[0];
}

// The tightest name for a pill: "Daily", "Refinement", "Vendor" (from "Call with the lock vendor").
function nick(title) {
    const s = short(title);
    const m = s.match(/^Call with (?:the |a )?(?:\S+ )?(\S+)$/);
    return m ? m[1].charAt(0).toUpperCase() + m[1].slice(1) : s;
}

// Local midnight of the date, as a Date.
function dayStart(date) {
    const d = new Date(date);
    d.setHours(0, 0, 0, 0);
    return d;
}

function addDays(date, n) {
    const d = new Date(date);
    d.setDate(d.getDate() + n);
    return d;
}

function sameDay(a, b) {
    return dayStart(a).getTime() === dayStart(b).getTime();
}

// Lowercase without accents, for search.
function fold(text) {
    return String(text || "")
        .normalize("NFD") // i18n: not text
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase();
}
