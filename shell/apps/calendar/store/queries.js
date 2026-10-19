// Pure queries over the merged event list: a day, a range, the next event, conflicts, free time, search, guests.
.pragma library

.import "../core/dates.js" as Dates

function sortDay(list) {
    return list.sort((a, b) => (b.allDay - a.allDay) || (a.start - b.start));
}

// Events overlapping [from, to).
function between(events, from, to) {
    const f = +from, t = +to;
    return events.filter(e => e.start < t && e.end > f);
}

// The local day of `date`, all day first.
function on(events, date) {
    const from = Dates.dayStart(date);
    return sortDay(between(events, from, Dates.addDays(from, 1)));
}

// The next timed, not long, not declined event not ended at `now`.
function next(events, now) {
    const t = +now;
    let best = null;
    for (const e of events)
        if (!e.allDay && !e.long && e.response !== "declined" && e.end > t && (!best || e.start < best.start))
            best = e;
    return best;
}

// Other visible timed events overlapping `event` (not long, not declined, not focus).
function conflicts(events, event) {
    if (!event || event.allDay || event.long)
        return [];
    return events.filter(e => e.id !== event.id && !e.allDay && !e.long && !e.focus && e.response !== "declined" && e.start < event.end && e.end > event.start);
}

// The end of the day's last timed (not long) event, or null.
function freeAfter(events, date) {
    let last = null;
    for (const e of on(events, date))
        if (!e.allDay && !e.long && e.response !== "declined" && (!last || e.end > last))
            last = e.end;
    return last ? new Date(last) : null;
}

// The first match of `q` (folded) in `text`: { snippet, from, to } or null.
// Titles keep their whole text; longer fields a window around the match.
function hit(text, q, whole) {
    const at = Dates.fold(text).indexOf(q);
    if (at < 0)
        return null;
    if (whole || text.length <= 60)
        return {
            snippet: text,
            from: at,
            to: at + q.length
        };
    const start = Math.max(0, at - 24);
    const prefix = start > 0 ? "…" : "";
    const snippet = prefix + text.substr(start, 60) + (start + 60 < text.length ? "…" : "");
    return {
        snippet: snippet,
        from: at - start + prefix.length,
        to: at - start + prefix.length + q.length
    };
}

function match(e, q) {
    const guests = e.attendees.map(a => a.name + " " + a.email).join(", ");
    const fields = [["title", e.title, true], ["location", [e.location, e.room].filter(Boolean).join(" · "), false], ["description", e.description, false], ["guests", guests, false]];
    for (const [field, text, whole] of fields) {
        const h = text ? hit(text, q, whole) : null;
        if (h)
            return Object.assign({
                event: e,
                field: field
            }, h);
    }
    return null;
}

// { upcoming: [Hit], past: [Hit] }, accent folded; past newest first.
function search(events, query, now) {
    const q = Dates.fold(query).trim();
    const out = {
        upcoming: [],
        past: []
    };
    if (q === "")
        return out;
    for (const e of events) {
        const h = match(e, q);
        if (h)
            (e.end > now ? out.upcoming : out.past).push(h);
    }
    out.upcoming.sort((a, b) => a.event.start - b.event.start);
    out.past.sort((a, b) => b.event.start - a.event.start);
    return out;
}

// [{ name, email }] seen in the raw events (organizers and guests), me left out.
function guests(rawEvents) {
    const seen = {};
    for (const e of rawEvents)
        for (const p of (e.attendees || []).concat(e.organizer ? [e.organizer] : []))
            if (p.email && !p.self && !seen[p.email])
                seen[p.email] = {
                    name: p.displayName || p.email,
                    email: p.email
                };
    return Object.values(seen).sort((a, b) => a.name.localeCompare(b.name));
}
