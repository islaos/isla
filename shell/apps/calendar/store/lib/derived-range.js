// The derived event lists' lookups: the events of a date range and the accounts the helper should show.
.pragma library
.import "../../core/dates.js" as Dates

// The events of `slots` overlapping [from, to), in the list's order, from the
// days (`days`, day start to indices) the range touches, walked by date
// (new Date(y, m, d + k) is each day's own midnight, DST gaps included).
function between(days, slots, from, to) {
    const f = +from, t = +to;
    const first = new Date(f);
    const mark = new Uint8Array(slots.length);
    const hit = [];
    for (let k = 0;; k++) {
        const d = Dates.dayStart(new Date(first.getFullYear(), first.getMonth(), first.getDate() + k)).getTime();
        if (d >= t)
            break;
        for (const i of days[d] || [])
            if (!mark[i]) {
                mark[i] = 1;
                hit.push(i);
            }
    }
    const out = [];
    for (const i of hit.sort((a, b) => a - b)) {
        const e = slots[i];
        if (e && e.start < t && e.end > f)
            out.push(e);
    }
    return out;
}

// The accounts and calendars the helper should show: the `view`
// request's `accounts`, in the island's order.
function shown(accs, cals) {
    return accs.filter(a => a.connected && !a.hidden && a.state !== "blocked").map(a => ({
                id: a.id,
                calendars: cals.filter(c => c.accountId === a.id && c.visible).map(c => c.id)
            }));
}
