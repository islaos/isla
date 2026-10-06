// The compose draft: the form's state from an event, a partial draft or defaults, and the store drafts for create and update.
.pragma library
.import "../core/dates.js" as Dates

const WEEKDAYS_RULE = "RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR";
const BYDAY = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"];
const REMINDERS = [[-1, "No reminder"], [5, "5 min before"], [10, "10 min before"], [30, "30 min before"], [60, "1 hour before"], [1440, "1 day before"]];

function minOf(hm) {
    return hm[0] * 60 + hm[1];
}
function hmOf(min) {
    return [Math.floor(min / 60) % 24, min % 60];
}
function fmt(hm) {
    return Dates.pad(hm[0]) + ":" + Dates.pad(hm[1]);
}
function hmOfDate(d) {
    return [d.getHours(), d.getMinutes()];
}
function at(day, hm) {
    return new Date(day.getFullYear(), day.getMonth(), day.getDate(), hm[0], hm[1]);
}
function isDate(x) {
    return !!x && typeof x.getTime === "function";
}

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
function recurText(f) {
    if (f.recur === "custom")
        return f.recurText || "Custom";
    if (f.recur === "weekly")
        return "Every " + Dates.WD[f.day.getDay()];
    return f.recur === "weekdays" ? "Weekdays" : "Does not repeat";
}
function recurRules(f) {
    if (f.recur === "weekdays")
        return [WEEKDAYS_RULE];
    if (f.recur === "weekly")
        return ["RRULE:FREQ=WEEKLY;BYDAY=" + BYDAY[f.day.getDay()]];
    return f.recur === "custom" ? f.recurRules.slice() : [];
}

// The next half hour on today (from `now`), 9:00 on other days.
function defaultStart(day, now) {
    if (!Dates.sameDay(day, now))
        return [9, 0];
    return hmOf(Math.min(23 * 60, Math.ceil((now.getHours() * 60 + now.getMinutes() + 1) / 30) * 30));
}

// The form state of an event (edit, or a duplicate when `copy`).
function fromEvent(ev, copy) {
    return {
        id: copy ? "" : ev.id,
        title: copy ? ev.title + " (copy)" : ev.title,
        day: Dates.dayStart(ev.start),
        start: hmOfDate(ev.start),
        end: hmOfDate(ev.end),
        allDay: ev.allDay,
        calendarId: ev.calendarId,
        meet: ev.meetUrl !== "",
        hadMeet: !copy && ev.meetUrl !== "",
        meetUrl: copy ? "" : ev.meetUrl,
        guests: (ev.attendees || []).filter(p => !p.self).map(p => ({
                    name: p.name,
                    email: p.email
                })),
        location: ev.location || "",
        description: ev.description || "",
        reminder: ev.reminders && ev.reminders.length ? ev.reminders[0] : -1,
        recur: recurKind(ev.recurrence),
        recurRules: (ev.recurrence || []).slice(),
        recurText: ev.recurrenceText || ""
    };
}

// The day, start and end of a new draft: Date start/end win, else [h, m]
// (startHm, endHm), else the defaults on `day` or the day in view.
function whenOf(d, now, viewDay) {
    const timed = isDate(d.start);
    const day = Dates.dayStart(timed ? d.start : d.day || viewDay || now);
    const start = timed ? hmOfDate(d.start) : d.startHm || defaultStart(day, now);
    const end = isDate(d.end) ? hmOfDate(d.end) : d.endHm || hmOf(Math.min(minOf(start) + 60, 24 * 60 - 15));
    return {
        day: day,
        start: start,
        end: end
    };
}

function textOf(value) {
    return value || "";
}

// The form state from view.draft: { id } loads the event; other fields
// override the defaults.
function normalize(draft, store, now, viewDay, defaultCalendarId) {
    const d = draft || {};
    const ev = d.id ? store.find(d.id) : null;
    if (ev)
        return fromEvent(ev, false);
    const when = whenOf(d, now, viewDay);
    return {
        id: "",
        title: textOf(d.title),
        day: when.day,
        start: when.start,
        end: when.end,
        allDay: !!d.allDay,
        calendarId: d.calendarId || defaultCalendarId,
        meet: !!d.meet,
        hadMeet: false,
        meetUrl: "",
        guests: (d.people || []).slice(),
        location: textOf(d.location),
        description: textOf(d.description),
        reminder: d.reminder === undefined || d.reminder === null ? 10 : d.reminder,
        recur: recurKind(d.recurrence),
        recurRules: (d.recurrence || []).slice(),
        recurText: ""
    };
}

// Start and end Dates of the state (all day: midnight to midnight).
function range(f) {
    if (f.allDay)
        return {
            start: Dates.dayStart(f.day),
            end: Dates.addDays(Dates.dayStart(f.day), 1)
        };
    const s = at(f.day, f.start);
    let e = at(f.day, f.end);
    if (e <= s)
        e = new Date(s.getTime() + 30 * 60000);
    return {
        start: s,
        end: e
    };
}

// CalendarStore.create's draft.
function toCreate(f) {
    const r = range(f);
    return {
        title: f.title.trim() || "Untitled",
        start: r.start,
        end: r.end,
        allDay: f.allDay,
        calendarId: f.calendarId,
        location: f.location,
        description: f.description,
        meet: f.meet,
        guests: f.guests.map(g => g.email),
        reminder: f.reminder,
        recurrence: recurRules(f),
        notify: true
    };
}

// CalendarStore.update's draft: only the fields that changed since `orig`.
function toUpdate(f, orig) {
    const now = toCreate(f);
    const was = toCreate(orig);
    const out = {};
    for (const k of Object.keys(now)) {
        if (k !== "notify" && JSON.stringify(now[k]) !== JSON.stringify(was[k]))
            out[k] = now[k];
    }
    return out;
}

// Duplicate: a new draft from an event, " (copy)" in the title.
function duplicate(ev) {
    const f = fromEvent(ev, true);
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
        recurrence: f.recurRules
    };
}
