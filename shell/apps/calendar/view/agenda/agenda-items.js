// The agenda's flat list: per day in view (the first always, then days with events) its header, rows, the now line, the empty line and a gap.
.pragma library
.import "../calendar-days.js" as Days

const DAYS = 28;

// `eventsOn(date)` gives a day's events; returns [{ kind: "head"|"row"|"now"|"none"|"gap", section, day, event }].
function build(start, now, eventsOn) {
    const out = [];
    for (let i = 0; i < DAYS; i++) {
        const d = Days.addDays(start, i);
        const evs = eventsOn(d).filter(x => x.allDay || Days.sameDay(x.start, d));
        if (!evs.length && i > 0)
            continue;
        const section = String(d.getTime());
        const push = (kind, event) => out.push({ kind, section, day: d, event: event || null });
        push("head");
        const ordered = evs.filter(x => x.allDay).concat(evs.filter(x => !x.allDay));
        const today = Days.sameDay(d, now);
        let placed = !today;
        for (const e of ordered) {
            if (!placed && !e.allDay && e.start > now) {
                push("now");
                placed = true;
            }
            push("row", e);
        }
        if (!placed && ordered.some(e => !e.allDay))
            push("now");
        if (!ordered.length)
            push("none");
        push("gap");
    }
    return out;
}
