// Calendar copy for the pill in English, dates and times in the system locale: "in 8 min", lengths, short titles, RSVP counts.
.pragma library

const MIN = 60000;
const DAY = 86400000;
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
    return d ? Qt.formatTime(d, Qt.locale().timeFormat(SHORT)) : "";
}

// The short time without ":00": "8 PM", "20", "9:30 PM".
function hmShort(d) {
    const f = Qt.locale().timeFormat(SHORT);
    return Qt.formatTime(d, d.getMinutes() ? f : f.replace(/[:.]mm/, ""));
}

// The widest short time of the day, to size time columns.
function widestTime() {
    return hm(new Date(2026, 0, 1, 22, 58));
}

// Minutes as a length: "30 min", "1h", "1h20".
function dur(min) {
    if (min < 60)
        return min + " min";
    const h = Math.floor(min / 60), m = min % 60;
    return m ? h + "h" + pad(m) : h + "h";
}

function lengthOf(e) {
    return Math.round((e.end - e.start) / MIN);
}

// "2:00 PM to 3:00 PM".
function span(e) {
    return e.allDay ? "All day" : hm(e.start) + " to " + hm(e.end);
}

// A distance in ms: "in 8 min", "in 1h20", "now", "5 min ago".
function rel(ms) {
    const min = Math.round(ms / MIN);
    if (Math.abs(min) < 1)
        return "now";
    const a = Math.abs(min);
    const t = a < 60 ? a + " min" : dur(a);
    return min > 0 ? "in " + t : t + " ago";
}

// A countdown in ms: "4:59", "1:04:59" (whole seconds rounded up).
function clock(ms) {
    const s = Math.max(0, Math.ceil(ms / 1000));
    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), r = s % 60;
    return h ? h + ":" + pad(m) + ":" + pad(r) : m + ":" + pad(r);
}

// The locale's long date without weekday and year: "MMMM d", "d 'de' MMMM".
function monthDayFormat() {
    return Qt.locale().dateFormat(LONG).replace(/d{4}[,.]?\s*/, "").replace(/[\s,.]*('[^']*'\s*)?y+[.]?/, "").trim();
}

// "Tuesday, October 6".
function dateLong(d) {
    return cap(Qt.locale().dayName(d.getDay(), LONG)) + ", " + Qt.formatDate(d, monthDayFormat());
}

// "Tue Oct 6".
function dateShort(d) {
    return cap(Qt.locale().dayName(d.getDay(), SHORT)) + " " + Qt.formatDate(d, monthDayFormat().replace("MMMM", "MMM"));
}

// "TUE".
function dayShort(d) {
    return Qt.locale().dayName(d.getDay(), SHORT).replace(".", "").toUpperCase();
}

// "Wednesday".
function weekday(d) {
    return Qt.locale().dayName(d.getDay(), LONG);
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

function first(name) {
    return (name || "").split(" ")[0];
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
    if (!e)
        return "";
    if (e.meetCode)
        return "meet.google.com/" + e.meetCode;
    return (e.meetUrl || "").replace(/^https?:\/\//, "");
}

// The other attendees (me excluded).
function others(e) {
    return (e && e.attendees ? e.attendees : []).filter(a => !a.self);
}

function count(e, response) {
    return others(e).filter(a => a.response === response).length;
}

// "4 accepted · 1 maybe · 1 declined · 2 no reply".
function rsvpSummary(e) {
    const bits = [];
    const a = count(e, "accepted"), t = count(e, "tentative"), d = count(e, "declined"), q = count(e, "needsAction");
    if (a)
        bits.push(a + " accepted");
    if (t)
        bits.push(t + " maybe");
    if (d)
        bits.push(d + " declined");
    if (q)
        bits.push(q + " no reply");
    return bits.join(" · ");
}

function initials(name) {
    return (name || "?").split(" ").filter(Boolean).slice(0, 2).map(w => w[0]).join("").toUpperCase();
}

// A stable hue per name for the initials discs.
function hueOf(name) {
    let x = 0;
    for (const ch of name || "")
        x = (x * 31 + ch.codePointAt(0)) % 360;
    return x;
}

// Local midnight of `d`.
function dayOf(d) {
    const x = new Date(d);
    x.setHours(0, 0, 0, 0);
    return x;
}
