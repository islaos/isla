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
    if (n === 0) return qsTrId("calendar.jumpCalc.today");
    if (n === 1) return qsTrId("calendar.jumpCalc.tomorrow");
    if (n === -1) return qsTrId("calendar.jumpCalc.yesterday");
    return n > 0 ? inUnits(n, "days") : unitsAgo(-n, "days"); // i18n: not text
}

// "in 1 week" from the unit as typed ("week" or "weeks").
function inUnits(n, unit) {
    const u = unit.replace(/s$/, ""); // i18n: not text
    if (u === "week") return qsTrId("calendar.jumpCalc.inNWeekS", n);
    if (u === "month") return qsTrId("calendar.jumpCalc.inNMonthS", n);
    if (u === "year") return qsTrId("calendar.jumpCalc.inNYearS", n);
    return qsTrId("calendar.jumpCalc.inNDayS", n);
}

function unitsAgo(n, unit) {
    const u = unit.replace(/s$/, ""); // i18n: not text
    if (u === "week") return qsTrId("calendar.jumpCalc.nWeekSAgo", n);
    if (u === "month") return qsTrId("calendar.jumpCalc.nMonthSAgo", n);
    return qsTrId("calendar.jumpCalc.nDaySAgo", n);
}
