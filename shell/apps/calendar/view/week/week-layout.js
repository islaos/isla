// Week layout: overlap lanes per day (clusters of touching events, first free lane, any account) and the all-day band's lanes.
.pragma library
.import "../calendar-days.js" as Days

const H0 = 0;
const H1 = 24;
const HH = 40;

// Map id -> { lane, lanes } for one day's timed events.
function lanes(evs) {
    const out = {};
    let cluster = [];
    let end = 0;
    const flush = () => {
        const free = [];
        for (const e of cluster) {
            let i = free.findIndex(t => t <= +e.start);
            if (i < 0)
                i = free.push(0) - 1;
            free[i] = +e.end;
            out[e.id] = { lane: i, lanes: 0 };
        }
        for (const e of cluster)
            out[e.id].lanes = free.length;
        cluster = [];
    };
    const sorted = evs.slice().sort((a, b) => a.start - b.start || b.end - a.end);
    for (const e of sorted) {
        if (cluster.length && +e.start >= end) {
            flush();
            end = 0;
        }
        cluster.push(e);
        end = Math.max(end, +e.end);
    }
    flush();
    return out;
}

// One day's timed blocks: [{ event, top, height, lane, lanes }] clipped to 00:00..24:00.
function blocks(day, evs) {
    const pos = lanes(evs);
    const out = [];
    for (const e of evs) {
        const s = Math.max(H0 * 60, Days.minutesOf(e.start));
        const en = Math.min(H1 * 60, Days.sameDay(e.end, day) ? Days.minutesOf(e.end) : H1 * 60);
        if (en <= H0 * 60 || s >= H1 * 60)
            continue;
        out.push({
            event: e,
            top: (s - H0 * 60) / 60 * HH,
            height: Math.max(18, (en - s) / 60 * HH - 2),
            lane: pos[e.id].lane,
            lanes: pos[e.id].lanes
        });
    }
    return out;
}

// The all-day band across the week: [{ event, from, to, lane }] (columns 0..6).
function band(days, allDayOn) {
    const free = [];
    const seen = {};
    const out = [];
    days.forEach((d, i) => {
        for (const e of allDayOn(d)) {
            if (seen[e.id])
                continue;
            seen[e.id] = true;
            const span = Math.max(1, Math.round((e.end - Math.max(+e.start, +d)) / 86400000));
            const to = Math.min(6, i + span - 1);
            let lane = free.findIndex(l => l < i);
            if (lane < 0)
                lane = free.push(-1) - 1;
            free[lane] = to;
            out.push({ event: e, from: i, to, lane });
        }
    });
    return out;
}

// Where the week opens: the selection (or now) 4.5 hours below the top.
function openY(ref, viewport, total) {
    const m = Days.minutesOf(ref);
    return Math.max(0, Math.min(total - viewport, ((m - H0 * 60) / 60 - 4.5) * HH));
}
