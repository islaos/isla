// Calendar copy for the pill, dates and times in the interface's locale: "in 8 min", lengths, short titles, RSVP counts.
.pragma library
.import "../../../services/i18n/locale.js" as Lang

const MIN = 60000;
// Locale.FormatType values (enums are not reachable from a library).
const LONG = 0;
const SHORT = 1;

function pad(n) {
    return String(n).padStart(2, "0");
}

function cap(s) {
    return s.charAt(0).toUpperCase() + s.slice(1);
}

// The locale's short time: "9:30 AM", "09:30".
function hm(d) {
    return d ? Lang.chosen().toString(d, Lang.chosen().timeFormat(SHORT)) : "";
}

// The short time without ":00": "8 PM", "20", "9:30 PM".
function hmShort(d) {
    const f = Lang.chosen().timeFormat(SHORT);
    return Lang.chosen().toString(d, d.getMinutes() ? f : f.replace(/[:.]mm/, ""));
}

// The widest short time of the day, to size time columns.
function widestTime() {
    return hm(new Date(2026, 0, 1, 22, 58));
}

// Minutes as a length: "30 min", "1h", "1h20".
function dur(min) {
    if (min < 60) return min + " min"; // i18n: not text
    const h = Math.floor(min / 60),
        m = min % 60;
    return m ? h + "h" + pad(m) : h + "h";
}

function lengthOf(e) {
    return Math.round((e.end - e.start) / MIN);
}

// "2:00 PM to 3:00 PM".
function span(e) {
    return e.allDay ? qsTrId("glances.fmt.allDay") : qsTrId("glances.fmt.to").arg(hm(e.start)).arg(hm(e.end));
}

// A distance in ms: "in 8 min", "in 1h20", "now", "5 min ago".
function rel(ms) {
    const min = Math.round(ms / MIN);
    if (Math.abs(min) < 1) return qsTrId("glances.fmt.now");
    const a = Math.abs(min);
    const t = a < 60 ? a + " min" : dur(a); // i18n: not text
    return min > 0 ? qsTrId("glances.fmt.in").arg(t) : qsTrId("glances.fmt.ago").arg(t);
}

// A countdown in ms: "4:59", "1:04:59" (whole seconds rounded up).
function clock(ms) {
    const s = Math.max(0, Math.ceil(ms / 1000));
    const h = Math.floor(s / 3600),
        m = Math.floor((s % 3600) / 60),
        r = s % 60;
    return h ? h + ":" + pad(m) + ":" + pad(r) : m + ":" + pad(r);
}

// The locale's long date without weekday and year: "MMMM d", "d 'de' MMMM".
function monthDayFormat() {
    return Lang.chosen()
        .dateFormat(LONG)
        .replace(/d{4}[,.]?\s*/, "")
        .replace(/[\s,.]*('[^']*'\s*)?y+[.]?/, "")
        .trim();
}

// "Tuesday, October 6".
function dateLong(d) {
    return cap(Lang.chosen().dayName(d.getDay(), LONG)) + ", " + Lang.chosen().toString(d, monthDayFormat());
}

// "Tue Oct 6".
function dateShort(d) {
    return (
        cap(Lang.chosen().dayName(d.getDay(), SHORT)) +
        " " +
        Lang.chosen().toString(d, monthDayFormat().replace("MMMM", "MMM")) // i18n: not text
    );
}

// "TUE".
function dayShort(d) {
    return Lang.chosen().dayName(d.getDay(), SHORT).replace(".", "").toUpperCase();
}

// "Wednesday".
function weekday(d) {
    return Lang.chosen().dayName(d.getDay(), LONG);
}

// A short title for tight places: "Daily", "Refinement", "1:1 with Renata".
function short(title) {
    return (title || "").split(/ · |: |, /)[0];
}

// The tightest name for a pill: "Vendor" from "Call with the lock vendor".
function nick(title) {
    const s = short(title);
    const m = s.match(/^Call with (.+)$/i);
    return m ? cap(m[1].split(" ").pop()) : s;
}

function isMeet(e) {
    return !!(e && (e.meetUrl || e.meetCode));
}

// Within `min` minutes of a meeting with a link, or during it.
function soon(e, now, min) {
    return !e.allDay && isMeet(e) && now < e.end.getTime() && e.start.getTime() - now <= (min || 10) * MIN;
}

// "meet.google.com/xkp-qwrt-tyu".
function meetAddress(e) {
    if (!e) return "";
    if (e.meetCode) return "meet.google.com/" + e.meetCode;
    return (e.meetUrl || "").replace(/^https?:\/\//, "");
}

// Local midnight of `d`.
function dayOf(d) {
    const x = new Date(d);
    x.setHours(0, 0, 0, 0);
    return x;
}
