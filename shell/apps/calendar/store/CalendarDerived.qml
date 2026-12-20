// What the helper derives from the shown events (PROTOCOL.md, "View"): their order and overlaps, each day's events, today, tomorrow, the next one and the live meeting.
import QtQuick
import "../core/dates.js" as Dates
import "lib/derived-range.js" as Range

// CalendarModel hands it the helper's `view`, `agenda` and `live` events
// and builds its event list through `build`, which shapes the shown raw
// events into the view's order. The helper sorts and scans; this only
// places objects by key (account, calendar and id joined by newlines).
QtObject {
    id: derived

    // The last `view` (rev, events: [key], overlaps: [[i, [j]]], days, agenda),
    // its keys' indices, and the last agenda that matches it.
    property var view: null
    property var index: ({})
    property var agenda: null
    // The last `live`: { meeting, joinable }, events as keys.
    property var live: null
    // The rev the event list was last placed for, and the `agenda` and
    // `live` events that came after a newer `view`, held until it is.
    property int built: -1
    property var held: []

    // The view's events as shaped (null where the island lacks one yet).
    property var slots: []
    property var byKey: ({})
    // Day start (ms) to the indices of the events overlapping that day,
    // in day order (the view's `days`), placed with `slots`.
    property var days: ({})
    property var today: []
    property var tomorrow: []
    property var nextEvent: null

    // True when the event changes the event list (a `view`).
    function handle(m) {
        if (m.event === "view") {
            view = m;
            const at = {};
            m.events.forEach((k, i) => at[k] = i);
            index = at;
            agenda = m.agenda;
            return true;
        }
        if (view && built !== view.rev)
            held.push(m);
        else
            apply(m);
        return false;
    }

    function apply(m) {
        if (m.event === "agenda" && view && m.rev === view.rev) {
            agenda = m;
            fill();
        } else if (m.event === "live") {
            live = m;
        }
    }

    function clear() {
        view = null;
        index = {};
        agenda = null;
        live = null;
        built = -1;
        held = [];
        slots = [];
        byKey = {};
        days = {};
        fill();
    }

    // The events overlapping the local day of `date`, all day first, then
    // by start: one lookup, never a scan of every event.
    function on(date) {
        return (days[Dates.dayStart(date).getTime()] || []).map(i => slots[i]).filter(e => e);
    }

    // The events overlapping [from, to), in the list's order (see derived-range.js).
    function between(from, to) {
        return Range.between(days, slots, from, to);
    }

    // The accounts and calendars the helper should show: the `view`
    // request's `accounts`, in the island's order.
    function shown(accs, cals) {
        return Range.shown(accs, cals);
    }

    // The event list: each shown raw event of `snapshots` (account id to
    // { events }) that the view lists, shaped by `shape(raw, cal, acc)`
    // in the island's own order (what `spread`, demo mode's titles, walks),
    // then put in the view's order with its overlaps.
    function build(accs, cals, snapshots, shape, spread) {
        const out = new Array(view ? view.events.length : 0).fill(null);
        const walked = [];
        for (const a of accs) {
            if (!a.connected || a.hidden || a.state === "blocked" || !snapshots[a.id])
                continue;
            const byId = {};
            for (const c of cals)
                if (c.accountId === a.id && c.visible)
                    byId[c.id] = c;
            for (const raw of snapshots[a.id].events) {
                const i = index[a.id + "\n" + raw.calendar + "\n" + raw.id];
                if (i === undefined || !byId[raw.calendar] || raw.status === "cancelled")
                    continue;
                out[i] = shape(raw, byId[raw.calendar], a);
                walked.push(out[i]);
            }
        }
        if (spread)
            spread(walked);
        place(out);
        return out.filter(e => e);
    }

    function place(out) {
        for (const [i, js] of view ? view.overlaps : [])
            if (out[i])
                out[i].overlaps = js.filter(j => out[j]).map(j => out[j].id);
        const keyed = {};
        out.forEach((e, i) => {
            if (e)
                keyed[view.events[i]] = e;
        });
        const byDay = {};
        for (const [day, list] of view ? view.days || [] : [])
            byDay[day] = list;
        slots = out;
        byKey = keyed;
        days = byDay;
        fill();
        built = view ? view.rev : -1;
        const pending = held;
        held = [];
        for (const m of pending)
            apply(m);
    }

    function fill() {
        const pick = list => (list || []).map(i => slots[i]).filter(e => e);
        today = pick(agenda && agenda.today);
        tomorrow = pick(agenda && agenda.tomorrow);
        nextEvent = agenda && agenda.next !== null ? slots[agenda.next] ?? null : null;
    }
}
