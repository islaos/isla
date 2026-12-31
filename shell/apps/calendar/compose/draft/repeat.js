// The form's reminder and repeat vocabulary: labels, the RRULE kinds the picker offers, and the rules a kind writes.
.pragma library
.import "../../core/dates.js" as Dates

const WEEKDAYS_RULE = "RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"; // i18n: not text
const BYDAY = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]; // i18n: not text
const REMINDERS = [
    [-1, QT_TRID_NOOP("calendar.repeat.noReminder")],
    [5, QT_TRID_NOOP("calendar.repeat.5MinBefore")],
    [10, QT_TRID_NOOP("calendar.repeat.10MinBefore")],
    [30, QT_TRID_NOOP("calendar.repeat.30MinBefore")],
    [60, QT_TRID_NOOP("calendar.repeat.1HourBefore")],
    [1440, QT_TRID_NOOP("calendar.repeat.1DayBefore")],
];

// "No reminder", "10 min before"...
function reminderLabel(m) {
    const r = REMINDERS.find((x) => x[0] === m);
    return r ? qsTrId(r[1]) : qsTrId("calendar.repeat.before").arg(Dates.dur(m));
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
    if (f.recur === "custom") return f.recurText || qsTrId("calendar.repeat.custom");
    if (f.recur === "weekly") return qsTrId("calendar.repeat.every").arg(Dates.weekdayName(f.day.getDay()));
    return f.recur === "weekdays" ? qsTrId("calendar.repeat.weekdays") : qsTrId("calendar.repeat.doesNotRepeat");
}

// The RRULE list the form writes for its repeat kind.
function recurRules(f) {
    if (f.recur === "weekdays") return [WEEKDAYS_RULE];
    if (f.recur === "weekly") return ["RRULE:FREQ=WEEKLY;BYDAY=" + BYDAY[f.day.getDay()]]; // i18n: not text
    return f.recur === "custom" ? f.recurRules.slice() : [];
}
