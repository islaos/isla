// The "Go to" parser's date arithmetic and its "in 3 days" wording.
.pragma library

function addDays(d, n) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
}

function addMonths(d, n) {
    const last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate();
    return new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last));
}

function valid(y, m, d) {
    const x = new Date(y, m, d);
    return x.getMonth() === ((m % 12) + 12) % 12 && x.getDate() === d ? x : null;
}

// "today", "tomorrow", "in 3 days", "2 days ago".
function rel(date, today) {
    const n = Math.round((date - today) / 86400000);
    if (n === 0) return qsTr("today");
    if (n === 1) return qsTr("tomorrow");
    if (n === -1) return qsTr("yesterday");
    return n > 0 ? inUnits(n, "days") : unitsAgo(-n, "days"); // i18n: not text
}

// "in 1 week" from the unit as typed ("week" or "weeks").
function inUnits(n, unit) {
    const u = unit.replace(/s$/, ""); // i18n: not text
    if (u === "week") return qsTr("in %n week(s)", "", n);
    if (u === "month") return qsTr("in %n month(s)", "", n);
    if (u === "year") return qsTr("in %n year(s)", "", n);
    return qsTr("in %n day(s)", "", n);
}

function unitsAgo(n, unit) {
    const u = unit.replace(/s$/, ""); // i18n: not text
    if (u === "week") return qsTr("%n week(s) ago", "", n);
    if (u === "month") return qsTr("%n month(s) ago", "", n);
    return qsTr("%n day(s) ago", "", n);
}
