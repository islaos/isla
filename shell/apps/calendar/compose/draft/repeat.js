// The form's reminder and repeat vocabulary: labels, the RRULE kinds the picker offers, and the rules a kind writes.
.pragma library
.import "../../core/dates.js" as Dates

const WEEKDAYS_RULE = "RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR";
const BYDAY = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"];
const REMINDERS = [[-1, "No reminder"], [5, "5 min before"], [10, "10 min before"], [30, "30 min before"], [60, "1 hour before"], [1440, "1 day before"]];

// "No reminder", "10 min before"...
function reminderLabel(m) {
    const r = REMINDERS.find(x => x[0] === m);
    return r ? r[1] : Dates.dur(m) + " before";
}

// "none" | "weekdays" | "weekly" | "custom" from an RRULE list.
function recurKind(rules) {
    const r = (rules || [])[0] || "";
    if (!r)
        return "none";
    if (/BYDAY=MO,TU,WE,TH,FR$/.test(r))
        return "weekdays";
    if (/^RRULE:FREQ=WEEKLY(;BYDAY=\w\w)?$/.test(r))
        return "weekly";
    return "custom";
}

// The repeat row's text.
function recurText(f) {
    if (f.recur === "custom")
        return f.recurText || "Custom";
    if (f.recur === "weekly")
        return "Every " + Dates.WD[f.day.getDay()];
    return f.recur === "weekdays" ? "Weekdays" : "Does not repeat";
}

// The RRULE list the form writes for its repeat kind.
function recurRules(f) {
    if (f.recur === "weekdays")
        return [WEEKDAYS_RULE];
    if (f.recur === "weekly")
        return ["RRULE:FREQ=WEEKLY;BYDAY=" + BYDAY[f.day.getDay()]];
    return f.recur === "custom" ? f.recurRules.slice() : [];
}
