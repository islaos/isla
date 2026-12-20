// Pure helpers of the store's writes: the helper's draft, the calendar an RSVP answers from, the calendars' labels, the events a removal reaches.
.pragma library

// How each island field maps onto the helper's: [island key, helper key, conversion].
const MAP = [
    ["title", "title", v => v],
    ["allDay", "allDay", v => v],
    ["location", "location", v => v],
    ["description", "description", v => v],
    ["recurrence", "recurrence", v => v],
    ["start", "start", v => +v],
    ["end", "end", v => +v],
    ["guests", "attendees", v => v],
    ["reminder", "reminders", reminders]
];

// null clears them, a negative lead means none, else the one lead.
function reminders(r) {
    if (r === null)
        return null;
    return r < 0 ? [] : [r];
}

// The helper's draft from the island's: only the fields given.
function wire(d) {
    const out = {};
    for (const [from, to, convert] of MAP)
        if (d[from] !== undefined)
            out[to] = convert(d[from]);
    return out;
}

// "Family (Personal)", or just "Work" when the names match (`acc` is the calendar's account).
function calLabel(cal, acc) {
    return !acc || cal.name === acc.label ? cal.name : cal.name + " (" + acc.label + ")";
}

// The calendar an account answers from: the event's own, or the
// account's primary one when another invited account answers.
function answerCalendar(e, accountId, calendars) {
    if (accountId === e.accountId)
        return e.calendarId;
    const primary = calendars.find(c => c.accountId === accountId && c.primary);
    return primary ? primary.id : e.calendarId;
}

// The events a removal reaches, for the local drop.
function reach(e, scope, events) {
    if (!e.recurring || scope === "instance")
        return [e];
    return events.filter(x => x.recurringEventId === e.recurringEventId && (scope === "all" || x.start >= e.start));
}
