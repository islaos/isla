// The form's reminder and repeat vocabulary: labels, the RRULE kinds the picker offers, and the rules a kind writes.
.pragma library
.import "../../core/dates.js" as Dates

const WEEKDAYS_RULE = "RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"; // i18n: not text
const BYDAY = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]; // i18n: not text
const REMINDERS = [
    [-1, QT_TR_NOOP("No reminder")],
    [5, QT_TR_NOOP("5 min before")],
    [10, QT_TR_NOOP("10 min before")],
    [30, QT_TR_NOOP("30 min before")],
    [60, QT_TR_NOOP("1 hour before")],
    [1440, QT_TR_NOOP("1 day before")],
];

// "No reminder", "10 min before"...
function reminderLabel(m) {
    const r = REMINDERS.find((x) => x[0] === m);
    return r ? qsTr(r[1]) : qsTr("%1 before").arg(Dates.dur(m));
}

// "none" | "weekdays" | "weekly" | "custom" from an RRULE list.
function recurKind(rules) {
    const r = (rules || [])[0] || "";
    if (!r) return "none"; // i18n: not text
    if (/BYDAY=MO,TU,WE,TH,FR$/.test(r)) return "weekdays"; // i18n: not text
    if (/^RRULE:FREQ=WEEKLY(;BYDAY=\w\w)?$/.test(r)) return "weekly"; // i18n: not text
    return "custom"; // i18n: not text
}

// The repeat row's text.
function recurText(f) {
    if (f.recur === "custom") return f.recurText || qsTr("Custom");
    if (f.recur === "weekly") return qsTr("Every %1").arg(Dates.weekdayName(f.day.getDay()));
    return f.recur === "weekdays" ? qsTr("Weekdays") : qsTr("Does not repeat");
}

// The RRULE list the form writes for its repeat kind.
function recurRules(f) {
    if (f.recur === "weekdays") return [WEEKDAYS_RULE];
    if (f.recur === "weekly") return ["RRULE:FREQ=WEEKLY;BYDAY=" + BYDAY[f.day.getDay()]]; // i18n: not text
    return f.recur === "custom" ? f.recurRules.slice() : [];
}
