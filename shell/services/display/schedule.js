// Night light's schedule as time spans: when it is on (sunset to sunrise, or custom times), until when, and when it next turns on.
.pragma library
.import "sun.js" as Sun

const day = 86400000;

// "21:30" -> 1290 minutes, null when it is not a time of day.
function minutes(hm) {
    const m = /^(\d{1,2}):(\d{2})$/.exec(String(hm).trim());
    if (!m || +m[1] > 23 || +m[2] > 59)
        return null;
    return +m[1] * 60 + +m[2];
}

// 1290 -> "21:30".
function hm(mins) {
    const m = ((mins % 1440) + 1440) % 1440;
    return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
}

function midnight(ms, offsetDays) {
    const d = new Date(ms);
    d.setHours(0, 0, 0, 0);
    d.setDate(d.getDate() + offsetDays);
    return d.getTime();
}

// `start` (a local midnight) at `mins` minutes into the day, `days` on:
// through the calendar, so a 23 or 25 hour day keeps the wall time.
function at(start, days, mins) {
    const d = new Date(start);
    d.setDate(d.getDate() + days);
    d.setHours(Math.floor(mins / 60), mins % 60, 0, 0);
    return d.getTime();
}

// The night of the day starting at `start` (local midnight), [on, off].
// A polar night is the whole day; a polar day has none. A sunset followed
// by a polar night runs to the next midnight (merged with the night after);
// one followed by a polar day ends at the next midnight too, as the sun
// rises some time in that day.
function sunSpan(start, place) {
    const today = Sun.times(start + day / 2, place.latitude, place.longitude);
    if (today.polar === "night")
        return [start, at(start, 1, 0)];
    if (today.polar === "day")
        return null;
    const tomorrow = Sun.times(start + day * 1.5, place.latitude, place.longitude);
    return [today.sunset, tomorrow.polar ? at(start, 1, 0) : tomorrow.sunrise];
}

function customSpan(start, from, to) {
    return [at(start, 0, from), at(start, to <= from ? 1 : 0, to)];
}

// The spans around `now`, from the day before to two days on, in order
// and merged where they touch. `opts`: { schedule: "sun" | "custom",
// place: { latitude, longitude } (sun), from, to (custom, "HH:mm") }.
// Empty when the schedule cannot run (no place, bad times).
function spans(now, opts) {
    const from = minutes(opts.from), to = minutes(opts.to);
    if (opts.schedule === "sun" && (!opts.place || isNaN(opts.place.latitude) || isNaN(opts.place.longitude)))
        return [];
    if (opts.schedule === "custom" && (from === null || to === null || from === to))
        return [];
    const out = [];
    for (let i = -1; i <= 2; i++) {
        const start = midnight(now, i);
        const s = opts.schedule === "sun" ? sunSpan(start, opts.place) : customSpan(start, from, to);
        if (!s)
            continue;
        const last = out[out.length - 1];
        if (last && s[0] <= last[1])
            last[1] = Math.max(last[1], s[1]);
        else
            out.push(s);
    }
    return out;
}

// Where `now` stands in the schedule: `on`, the span it is in or the next
// one (`span`, [on, off], or null), and the last change before now
// (`changed`: { at, on }, or null), for the ease after it.
function plan(now, opts) {
    const all = spans(now, opts);
    const current = all.find(s => s[0] <= now && now < s[1]) ?? null;
    const next = all.find(s => s[0] > now) ?? null;
    let changed = null;
    for (const s of all) {
        if (s[0] <= now)
            changed = { at: s[0], on: true };
        if (s[1] <= now)
            changed = { at: s[1], on: false };
    }
    return {
        on: current !== null,
        span: current ?? next,
        changed: changed
    };
}
