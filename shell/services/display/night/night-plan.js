// Night light's plan reading: what the plan and a forced state say about the end of the on stretch, the next turn-on and the next deadline.
.pragma library

// A toggle made while the schedule had no span (no place yet, a polar
// day or night) was forced with no end: once the plan has a span it
// ends at the plan's next change, or drops if the plan agrees. True when
// `saved` changed.
function bound(saved, p) {
    if (saved.forced === "" || saved.forcedUntil > 0 || !p.span)
        return false;
    if (p.on === (saved.forced === "on"))
        saved.forced = "";
    else
        saved.forcedUntil = p.on ? p.span[1] : p.span[0];
    return true;
}

// The plan a forced state reads from where it ends (`planAt`), else `p`.
function planAfter(p, saved, planAt) {
    if (saved.forced === "" || saved.forcedUntil <= 0)
        return p;
    return planAt(saved.forcedUntil);
}

// The night shown on the sun schedule, else null.
function nightSpan(p, schedule) {
    return schedule === "sun" && p && p.span ? p.span : null;
}

// `until`, `nextOn` and `night` for the plan `p` (null: Manual). A
// forced state reads the plan from where it ends (`planAt`).
function describe(p, schedule, active, saved, now, planAt) {
    const out = {
        "until": 0,
        "nextOn": 0,
        "night": nightSpan(p, schedule)
    };
    if (!p)
        return out;
    const after = planAfter(p, saved, planAt);
    if (!after.span)
        return out;
    // A polar night's span runs to the end of the days planned: no
    // "until" then, just "On".
    const endsSoon = after.span[1] - now < 86400000;
    if (active && after.on)
        out.until = endsSoon ? after.span[1] : 0;
    else if (active)
        out.until = saved.forcedUntil;
    else
        out.nextOn = after.on ? saved.forcedUntil : after.span[0];
    return out;
}

// The deadline: the forced state's end or the plan's next change; a
// schedule with no change in sight (a polar day or night, no place)
// looks again at the next midnight. 0: none.
function deadline(p, saved, now) {
    const marks = [saved.forced !== "" ? saved.forcedUntil : 0, p && p.span ? (p.on ? p.span[1] : p.span[0]) : 0].filter(t => t > now);
    if (p && marks.length === 0) {
        const d = new Date(now);
        d.setHours(24, 0, 0, 0);
        marks.push(d.getTime());
    }
    return marks.length > 0 ? Math.min(...marks) : 0;
}

// A toggle against the plan `p`: forced on or off until the plan's next
// change, or not forced at all when the plan agrees.
function force(saved, p, on) {
    saved.forced = p.on === on ? "" : on ? "on" : "off";
    saved.forcedUntil = p.on === on || !p.span ? 0 : p.on ? p.span[1] : p.span[0];
}

// Whether the lamp is on: Manual's own switch, the forced state, or the plan.
function isOn(p, saved) {
    if (!p)
        return saved.manualOn;
    return saved.forced !== "" ? saved.forced === "on" : p.on;
}
