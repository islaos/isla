// The week grid's arrow-key step: the next event up or down that day, or the nearest one on the next day with events.
.pragma library
.import "../calendar-days.js" as Days

// No cursor yet: the next event still to end, else the first.
function first(per, now) {
    const all = [].concat(...per);
    return all.find(x => x.end > now) || all[0] || null;
}

// Up and down move within the cursor's day.
function vertical(list, cur, k) {
    const i = list.findIndex(x => x.id === cur.id);
    const next = i + (k === Qt.Key_Down ? 1 : -1);
    return list[Math.max(0, Math.min(list.length - 1, next))] || cur;
}

// Left and right: the event nearest in time of the next day that has any.
function sideways(per, di, cur, k) {
    const dir = k === Qt.Key_Right ? 1 : -1;
    const t = Days.minutesOf(cur.start);
    const gap = e => Math.abs(Days.minutesOf(e.start) - t);
    for (let j = di + dir; j >= 0 && j < 7; j += dir) {
        if (per[j].length)
            return per[j].reduce((a, b) => gap(b) < gap(a) ? b : a);
    }
    return cur;
}

// `days` are the week's seven, `per` their timed events, `cur` the cursor's event, `k` the key and `now` the clock.
function step(days, per, cur, k, now) {
    const di = cur ? days.findIndex(d => Days.sameDay(d, cur.start)) : -1;
    if (di < 0)
        return first(per, now);
    if (k === Qt.Key_Up || k === Qt.Key_Down)
        return vertical(per[di], cur, k);
    return sideways(per, di, cur, k);
}
