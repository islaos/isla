// The live meeting's phases (calendar-final SPEC 6, the mock's parts/live/machine.js): which meeting, which phase, the next boundary.
.pragma library

.import "../core/dates.js" as Dates

const MIN = 60000;
const ARRIVE_MS = 5000;
const ENDED_MS = 4000;
// Phase order when several meetings are live (SPEC 6.1).
const RANK = {
    "t0": 0,
    "t2": 1,
    "late": 2,
    "t10": 3,
    "lateLong": 4
};

// A fresh activity state: `act` is LiveCalendar's, mutated here.
function fresh() {
    return {
        joined: "",
        joinedAt: 0,
        ended: null,
        arrived: null,
        declined: {},
        done: {},
        resolved: {},
        later: {},
        collapsed: null,
        plan: null
    };
}

// far | t10 | t2 | t0 | late | lateLong | gone, from lead = start - now.
function phaseOf(e, now) {
    const lead = e.start - now;
    if (now >= +e.end)
        return "gone";
    if (lead > 10 * MIN)
        return "far";
    if (lead > 2 * MIN)
        return "t10";
    if (lead > 0)
        return "t2";
    if (lead > -3 * MIN)
        return "t0";
    return lead > -10 * MIN ? "late" : "lateLong";
}

// Timed, not long (a reminder kept on the calendar for the day or the
// week), with a conference link, not declined (events are the visible
// ones already), and not a call already left or a meeting dismissed.
function eligible(e, act) {
    return !e.allDay && !e.long && e.meetUrl !== "" && e.response !== "declined" && !act.declined[e.id] && !act.done[e.id];
}

function candidates(events, act, now) {
    return events.filter(e => eligible(e, act) && RANK[phaseOf(e, now)] !== undefined).sort((a, b) => RANK[phaseOf(a, now)] - RANK[phaseOf(b, now)] || a.start - b.start);
}

// The other conference meeting overlapping `e`, or null.
function clashOf(e, events, act) {
    return events.find(x => x.id !== e.id && eligible(x, act) && !x.focus && x.start < e.end && x.end > e.start) || null;
}

// In a call: the next conference meeting starting within 10 min; one
// that overlaps the call only through the "both" plan.
function nextAfter(e, events, act, now) {
    return events.find(x => x.id !== e.id && eligible(x, act) && x.start >= e.start && x.end > now && x.start - now <= 10 * MIN && (x.start >= e.end || (act.plan && act.plan.to === x.id))) || null;
}

function meeting(e, phase, act, extra) {
    return Object.assign({
        event: e,
        phase: phase,
        options: null,
        joinedAt: act.joinedAt || 0,
        endedAt: act.ended ? act.ended.at : 0,
        switchTo: null
    }, extra || {});
}

// The call in progress, or its ended note, or null (both may end here).
function callState(events, act, now) {
    if (act.joined) {
        const e = events.find(x => x.id === act.joined);
        if (e && now < e.end) {
            const nx = nextAfter(e, events, act, now);
            return meeting(e, "call", act, {
                switchTo: nx ? {
                    event: nx,
                    at: +nx.start
                } : null
            });
        }
        act.ended = {
            event: e,
            at: e ? Math.min(now, +e.end) : now
        };
        act.joined = "";
    }
    if (act.ended && act.ended.event && now >= act.ended.at && now - act.ended.at < ENDED_MS)
        return meeting(act.ended.event, "ended", act);
    act.ended = null;
    act.joinedAt = 0;
    return null;
}

// T-10: the arrival (5 s, only when first seen 9 min or more ahead), the
// overlap choice, or the countdown.
function arriveState(e, act, now, clash, dnd) {
    if (!act.arrived || act.arrived.id !== e.id || now < act.arrived.at)
        act.arrived = {
            id: e.id,
            at: now,
            fresh: e.start - now >= 9 * MIN
        };
    if (clash)
        return act.later[e.id] ? "count" : "conflict";
    const arriving = act.arrived.fresh && now - act.arrived.at < ARRIVE_MS;
    return arriving && !dnd ? "arrive" : "count";
}

// What the island shows now: { event, phase, options, joinedAt, endedAt,
// switchTo } or null. `dnd` (Do Not Disturb): count only, no arrival and
// no waiting room.
function want(events, act, now, dnd) {
    const call = callState(events, act, now);
    if (call)
        return call;
    const e = candidates(events, act, now)[0];
    if (!e)
        return null;
    const c = clashOf(e, events, act);
    const open = c && e.start <= c.start && !act.resolved[e.id] ? c : null;
    return meeting(e, phaseNow(e, act, now, open, dnd), act, {
        options: open ? [e, open] : null
    });
}

// The phase of the meeting shown: folded (snoozed, late, Esc) and Do Not
// Disturb keep it compact.
function phaseNow(e, act, now, open, dnd) {
    const ph = phaseOf(e, now);
    const folded = act.collapsed && act.collapsed.id === e.id && now < act.collapsed.until;
    if (ph === "t10")
        return arriveState(e, act, now, open, dnd);
    if (ph === "t2" || ph === "t0")
        return folded || dnd ? "count" : ph === "t2" ? "wait" : "start";
    return ph === "late" && !folded ? "late" : "lateMin";
}

// The next time (ms) anything above can change, or 0 for none.
function nextBoundary(events, act, now) {
    const times = [];
    for (const e of events) {
        if (!eligible(e, act) || now >= e.end)
            continue;
        const s = +e.start;
        times.push(s - 10 * MIN, s - 2 * MIN, s, s + 3 * MIN, s + 10 * MIN, +e.end);
    }
    if (act.arrived)
        times.push(act.arrived.at + ARRIVE_MS);
    if (act.ended)
        times.push(act.ended.at + ENDED_MS);
    if (act.collapsed)
        times.push(act.collapsed.until);
    const later = times.filter(t => t > now);
    return later.length ? Math.min(...later) : 0;
}

// The tightest name for a pill: "Daily", "Refinement", "Vendor" (from "Call with the lock vendor").
function nick(title) {
    const s = Dates.short(title);
    const m = s.match(/^Call with (?:the |a )?(?:\S+ )?(\S+)$/);
    return m ? m[1].charAt(0).toUpperCase() + m[1].slice(1) : s;
}
