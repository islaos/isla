// What the Calendar glance and its bubble mini say at `now`: the mock's glanceModel() and bubbleMini() over the Calendar provider.
.pragma library
.import "widgets/fmt.js" as Fmt

const MIN = 60000;

function live(e) {
    return e.response !== "declined";
}

// Long events (8 h or more) go with the all-day ones, never "now" or next.
function untimed(e) {
    return e.allDay || !!e.long;
}

function timed(list) {
    return list.filter(e => !untimed(e) && live(e));
}

// The joined call, or null.
function inCall(cal, now) {
    const m = cal.meeting;
    return m && m.phase === "call" && m.event && now < m.event.end.getTime() ? m : null;
}

function callElapsed(m, now) {
    return Fmt.clock(now - Math.max(m.joinedAt || 0, m.event.start.getTime()));
}

// An event running now (not focus, not declined, not the joined call).
function current(cal, now) {
    return timed(cal.today).find(e => !e.focus && e.start.getTime() <= now && now < e.end.getTime()) || null;
}

function tomorrowLine(cal) {
    const t = timed(cal.tomorrow)[0];
    return t ? "tomorrow " + Fmt.hm(t.start) + " " + Fmt.short(t.title) : "tomorrow is free";
}

function nextModel(nx, today, now) {
    const lead = nx.start.getTime() - now;
    const left = today.filter(e => e.start.getTime() > now && e !== nx).length;
    return {
        mode: "next", color: nx.color, title: Fmt.short(nx.title),
        when: lead <= 3 * 3600000 ? Fmt.rel(lead) : "at " + Fmt.hm(nx.start),
        rest: left ? "+" + left + " today" : "last today", event: nx, invite: !!nx.invite
    };
}

function restModel(cal, now) {
    const ad = cal.today.filter(e => untimed(e) && live(e));
    if (ad.length)
        return {
            mode: "allday", glyph: ad[0].calendarGlyph || "", glyphColor: ad[0].color, title: ad[0].title, when: "all day",
            rest: ad.length > 1 ? "+" + (ad.length - 1) + " · no times" : "no times today", event: ad[0]
        };
    const had = cal.today.some(e => !untimed(e));
    return { mode: "empty", hollow: true, title: had ? "Free the rest of the day" : "Nothing today", rest: tomorrowLine(cal) };
}

// { mode, color, hollow, glyph, glyphColor, title, when, rest, progress, event, invite }
function glance(cal, now) {
    if (cal.status === "signedOut")
        return { mode: "signedOut", glyph: "account", title: "Calendar", when: "Connect account" };
    if (cal.status === "loading")
        return { mode: "loading", glyph: "sync", title: "Calendar", rest: "syncing…" };
    const call = inCall(cal, now);
    if (call)
        return { mode: "call", title: Fmt.short(call.event.title), when: "in call " + callElapsed(call, now) };
    const cur = current(cal, now);
    if (cur)
        return {
            mode: "meeting", color: cur.color, title: Fmt.short(cur.title), when: "now",
            rest: "ends " + Fmt.rel(cur.end.getTime() - now),
            progress: (now - cur.start.getTime()) / (cur.end.getTime() - cur.start.getTime()), event: cur
        };
    const today = timed(cal.today).filter(e => e.end.getTime() > now);
    const nx = today.find(e => e.start.getTime() > now);
    return nx ? nextModel(nx, today, now) : restModel(cal, now);
}

// The next timed meeting with a link not ended, or null.
function nextMeet(cal, now) {
    return timed(cal.today.concat(cal.tomorrow)).find(e => Fmt.isMeet(e) && e.end.getTime() > now) || null;
}

// The bubble mini: { glyph ("account"|"check"), dot, text, call, alert }.
function mini(cal, now) {
    if (cal.status === "signedOut")
        return { glyph: "account" };
    const call = inCall(cal, now);
    if (call)
        return { call: true, text: callElapsed(call, now) };
    const meet = nextMeet(cal, now);
    if (meet) {
        const lead = meet.start.getTime() - now;
        if (lead <= 10 * MIN)
            return { dot: meet.color, text: lead > 0 ? Fmt.clock(lead) : "now", alert: lead <= 2 * MIN && lead > -3 * MIN };
    }
    const nx = timed(cal.today).find(e => e.start.getTime() > now);
    if (nx)
        return { text: Fmt.hm(nx.start) };
    const cur = current(cal, now);
    if (cur)
        return { dot: cur.color, text: "now" };
    return { glyph: "check" };
}
