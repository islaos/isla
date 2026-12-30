// The form's draft turned outward: its date range, the create and update drafts for the store, and a duplicate.
.pragma library
.import "../../core/dates.js" as Dates
.import "draft.js" as Draft
.import "repeat.js" as Repeat

// Start and end Dates of the state (all day: midnight to midnight).
function range(f) {
    if (f.allDay)
        return {
            start: Dates.dayStart(f.day),
            end: Dates.addDays(Dates.dayStart(f.day), 1),
        };
    const s = Draft.at(f.day, f.start);
    let e = Draft.at(f.day, f.end);
    if (e <= s) e = new Date(s.getTime() + 30 * 60000);
    return {
        start: s,
        end: e,
    };
}

// CalendarStore.create's draft.
function toCreate(f) {
    const r = range(f);
    return {
        title: f.title.trim() || "Untitled", // i18n: not text
        start: r.start,
        end: r.end,
        allDay: f.allDay,
        calendarId: f.calendarId,
        location: f.location,
        description: f.description,
        meet: f.meet,
        guests: f.guests.map((g) => g.email),
        reminder: f.reminder,
        recurrence: Repeat.recurRules(f),
        notify: true,
    };
}

// CalendarStore.update's draft: only the fields that changed since `orig`.
function toUpdate(f, orig) {
    const now = toCreate(f);
    const was = toCreate(orig);
    const out = {};
    for (const k of Object.keys(now)) {
        if (k !== "notify" && JSON.stringify(now[k]) !== JSON.stringify(was[k])) out[k] = now[k];
    }
    return out;
}

// Duplicate: a new draft from an event, " (copy)" in the title.
function duplicate(ev) {
    const f = Draft.fromEvent(ev, true);
    const r = range(f);
    return {
        title: f.title,
        start: r.start,
        end: r.end,
        allDay: f.allDay,
        calendarId: ev.readOnly ? "" : f.calendarId,
        meet: f.meet,
        people: f.guests,
        location: f.location,
        description: f.description,
        reminder: f.reminder,
        recurrence: f.recurRules,
    };
}
