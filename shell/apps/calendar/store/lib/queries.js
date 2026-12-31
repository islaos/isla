// Pure queries over events: conflicts, free time, search, guests (a day's and a range's events come from the helper's day index, CalendarDerived).
.pragma library

.import "../../core/dates.js" as Dates

// Other visible timed events overlapping `event` (not long, not declined,
// not focus), from `events` (those overlapping it, or any superset).
function conflicts(events, event) {
    if (!event || event.allDay || event.long) return [];
    return events.filter(
        (e) =>
            e.id !== event.id &&
            !e.allDay &&
            !e.long &&
            !e.focus &&
            e.response !== "declined" &&
            e.start < event.end &&
            e.end > event.start
    );
}

// The end of the day's last timed (not long) event, or null; `day` is
// that day's events.
function freeAfter(day) {
    let last = null;
    for (const e of day) if (!e.allDay && !e.long && e.response !== "declined" && (!last || e.end > last)) last = e.end;
    return last ? new Date(last) : null;
}

// The first match of `q` (folded) in `text`: { snippet, from, to } or null.
// Titles keep their whole text; longer fields a window around the match.
function hit(text, q, whole) {
    const at = Dates.fold(text).indexOf(q);
    if (at < 0) return null;
    if (whole || text.length <= 60)
        return {
            snippet: text,
            from: at,
            to: at + q.length,
        };
    const start = Math.max(0, at - 24);
    const prefix = start > 0 ? "…" : "";
    const snippet = prefix + text.substr(start, 60) + (start + 60 < text.length ? "…" : "");
    return {
        snippet: snippet,
        from: at - start + prefix.length,
        to: at - start + prefix.length + q.length,
    };
}

function match(e, q) {
    const guests = e.attendees.map((a) => a.name + " " + a.email).join(", ");
    const fields = [
        ["title", e.title, true],
        ["location", [e.location, e.room].filter(Boolean).join(" · "), false],
        ["description", e.description, false],
        ["guests", guests, false],
    ];
    for (const [field, text, whole] of fields) {
        const h = text ? hit(text, q, whole) : null;
        if (h)
            return Object.assign(
                {
                    event: e,
                    field: field,
                },
                h
            );
    }
    return null;
}

// { upcoming: [Hit], past: [Hit] }, accent folded; past newest first.
function search(events, query, now) {
    const q = Dates.fold(query).trim();
    const out = {
        upcoming: [],
        past: [],
    };
    if (q === "") return out;
    for (const e of events) {
        const h = match(e, q);
        if (h) (e.end > now ? out.upcoming : out.past).push(h);
    }
    out.upcoming.sort((a, b) => a.event.start - b.event.start);
    out.past.sort((a, b) => b.event.start - a.event.start);
    return out;
}

// Everyone named on an event: its guests and its organizer.
function people(e) {
    return (e.attendees || []).concat(e.organizer ? [e.organizer] : []);
}

// [{ name, email }] seen in the raw events (organizers and guests), me left out.
function guests(rawEvents) {
    const seen = {};
    const others = rawEvents.flatMap(people).filter((p) => p.email && !p.self);
    for (const p of others) seen[p.email] = seen[p.email] || { name: p.displayName || p.email, email: p.email };
    return Object.values(seen).sort((a, b) => a.name.localeCompare(b.name));
}

// The calendar colours the pickers offer: { color, name }.
const palette = [
    ["#5fb4f0", QT_TRID_NOOP("calendar.queries.blue")],
    ["#4fd1c5", QT_TRID_NOOP("calendar.queries.turquoise")],
    ["#5ccf8f", QT_TRID_NOOP("calendar.queries.green")],
    ["#e8c547", QT_TRID_NOOP("calendar.queries.yellow")],
    ["#f6a04d", QT_TRID_NOOP("calendar.queries.orange")],
    ["#ef7d7d", QT_TRID_NOOP("calendar.queries.tomato")],
    ["#f08ec0", QT_TRID_NOOP("calendar.queries.pink")],
    ["#c08ef0", QT_TRID_NOOP("calendar.queries.lavender")],
].map(([color, name]) => ({
    color: color,
    name: name,
}));

// When the last account synced, or null.
function syncedAt(accounts) {
    const times = accounts.filter((a) => a.syncedAt).map((a) => a.syncedAt.getTime());
    return times.length ? new Date(Math.max(...times)) : null;
}

// New events go to the default account's primary writable calendar, else any writable one.
function defaultCalendar(connected, calendars) {
    const acc = connected.find((a) => a.isDefault);
    return (
        calendars.find((c) => acc && c.accountId === acc.id && c.primary && c.writable) ??
        calendars.find((c) => c.writable) ??
        null
    );
}

// True when every synced window already covers [from, to).
function covered(snapshots, from, to) {
    const snaps = Object.values(snapshots);
    return snaps.length > 0 && snaps.every((s) => s.from <= from && s.to >= to);
}
