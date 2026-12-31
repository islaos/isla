// The compose draft: the form's state from an event, a partial draft or defaults, and the store drafts for create and update.
.pragma library
.import "../../core/dates.js" as Dates
.import "repeat.js" as Repeat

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

// The next half hour on today (from `now`), 9:00 on other days.
function defaultStart(day, now) {
    if (!Dates.sameDay(day, now)) return [9, 0];
    return hmOf(Math.min(23 * 60, Math.ceil((now.getHours() * 60 + now.getMinutes() + 1) / 30) * 30));
}

// The form state of an event (edit, or a duplicate when `copy`).
function fromEvent(ev, copy) {
    return {
        id: copy ? "" : ev.id,
        title: copy ? ev.title + " (copy)" : ev.title, // i18n: not text
        day: Dates.dayStart(ev.start),
        start: hmOfDate(ev.start),
        end: hmOfDate(ev.end),
        allDay: ev.allDay,
        calendarId: ev.calendarId,
        meet: ev.meetUrl !== "",
        hadMeet: !copy && ev.meetUrl !== "",
        meetUrl: copy ? "" : ev.meetUrl,
        guests: (ev.attendees || [])
            .filter((p) => !p.self)
            .map((p) => ({
                name: p.name,
                email: p.email,
            })),
        location: ev.location || "",
        description: ev.description || "",
        reminder: ev.reminders && ev.reminders.length ? ev.reminders[0] : -1,
        recur: Repeat.recurKind(ev.recurrence),
        recurRules: (ev.recurrence || []).slice(),
        recurText: ev.recurrenceText || "",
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
        end: end,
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
    if (ev) return fromEvent(ev, false);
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
        recur: Repeat.recurKind(d.recurrence),
        recurRules: (d.recurrence || []).slice(),
        recurText: "",
    };
}

// The draft with one key changed.
function assign(f, key, value) {
    const next = Object.assign({}, f);
    next[key] = value;
    return next;
}

// A new start keeps the length.
function restart(f, hm) {
    const len = minOf(f.end) - minOf(f.start);
    return Object.assign({}, f, {
        start: hm,
        end: hmOf(Math.min(minOf(hm) + len, 24 * 60 - 15)),
    });
}
