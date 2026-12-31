// Words the mail views show: people's names and initials, list and message dates (Qt's locale formats), sizes, a hue per person.
.pragma library
.import "../../../services/i18n/locale.js" as Locale
.import "../../../services/i18n/fill.js" as Fill

const SHORT = 1;

function loc() {
    return Locale.chosen();
}

// "Ana Lima" from a Person, else the address's local part ("ana.lima").
function name(p) {
    if (!p) return "";
    if (p.name) return p.name;
    const email = p.email || "";
    return email.includes("@") ? email.split("@")[0] : email;
}

// The name the lists and heads show: the helper calls the account itself "me".
function sender(p) {
    return p && p.name === "me" ? qsTrId("mail.mailFormat.me") : name(p);
}

// The first word of the name, for lists of several people ("Ana, Bruno").
function first(p) {
    const n = name(p).trim();
    const space = n.indexOf(" ");
    return n.includes("@") || space < 0 ? n : n.slice(0, space);
}

function initials(text) {
    const words = String(text || "?")
        .replace(/[^A-Za-z0-9\u00C0-\u024F\s]/g, " ")
        .trim()
        .split(/\s+/)
        .filter((w) => w !== "");
    if (!words.length) return "?";
    const a = words[0].charAt(0);
    const b = words.length > 1 ? words[words.length - 1].charAt(0) : "";
    return (a + b).toUpperCase();
}

// A stable hue (0 to 360) for a name or address.
function hueOf(text) {
    let h = 0;
    const s = String(text || "");
    for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360;
    return h;
}

// The list's senders: one full name, else first names ("Ana, Bruno, me").
function people(list) {
    const ps = list || [];
    if (ps.length === 1) return sender(ps[0]);
    return ps.map((p) => (p.name === "me" ? sender(p) : first(p))).join(", ");
}

// Recipients for a header line: "Ana Lima, bruno@example.com".
function recipients(list) {
    return (list || [])
        .map((p) => (p.name === "me" ? qsTrId("mail.mailFormat.meAccountItselfAs") : name(p)))
        .join(", ");
}

// A Person as "Ana Lima <ana@example.com>", or the bare address.
function full(p) {
    if (!p) return "";
    const shown = p.name ? sender(p) : "";
    return shown && p.email ? shown + " <" + p.email + ">" : p.email || shown;
}

function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

function hm(date) {
    return loc().toString(date, loc().timeFormat(SHORT));
}

// A list row's date: the time today, "Oct 12" this year, the short date before.
function listDate(ms, now) {
    const d = new Date(ms);
    if (sameDay(d, now)) return hm(d);
    if (d.getFullYear() === now.getFullYear()) return loc().toString(d, qsTrId("mail.mailFormat.mmmD"));
    return loc().toString(d, loc().dateFormat(SHORT));
}

// A message's date: "Wed, Oct 29, 14:05", the year added before this one.
function messageDate(ms, now) {
    const d = new Date(ms);
    const day = loc().toString(
        d,
        d.getFullYear() === now.getFullYear()
            ? qsTrId("mail.mailFormat.dddMmmD")
            : qsTrId("mail.mailFormat.dddMmmDYyyy")
    );
    return day + ", " + hm(d);
}

// A list row as a screen reader says it.
function spoken(t, unread, now) {
    const said = [people(t.people), t.subject, listDate(t.date, now)];
    return unread ? Fill.fill(qsTrId("mail.mailFormat.unread"), said) : said.join(", ");
}

// "840 KB", "2.4 MB".
function size(bytes) {
    const b = Number(bytes) || 0;
    if (b < 1024) return b + " B";
    if (b < 1048576) return Math.round(b / 1024) + " KB"; // i18n: not text
    return Locale.decimal((b / 1048576).toFixed(1)) + " MB"; // i18n: not text
}

// Re: and Fwd: once, never stacked.
function subjectFor(mode, subject) {
    const s = String(subject || "");
    if (mode === "forward") return /^fwd?:/i.test(s) ? s : "Fwd: " + s; // i18n: not text
    return /^re:/i.test(s) ? s : "Re: " + s; // i18n: not text
}
