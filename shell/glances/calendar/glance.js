// What the Calendar glance and its bubble mini say at `now`: the mock's glanceModel() and bubbleMini() over the Calendar provider.
.pragma library
.import "widgets/fmt.js" as Fmt
.import "../../services/i18n/fill.js" as Fill

const MIN = 60000;

function live(e) {
    return e.response !== "declined";
}

// Long events (8 h or more) go with the all-day ones, never "now" or next.
function untimed(e) {
    return e.allDay || !!e.long;
}

function timed(list) {
    return list.filter((e) => !untimed(e) && live(e));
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
    return timed(cal.today).find((e) => !e.focus && e.start.getTime() <= now && now < e.end.getTime()) || null;
}

function tomorrowLine(cal) {
    const t = timed(cal.tomorrow)[0];
    if (!t) return qsTrId("glances.glance.tomorrowIsFree");
    return Fill.fill(qsTrId("glances.glance.tomorrow"), [Fmt.hm(t.start), Fmt.short(t.title)]);
}

function nextModel(nx, today, now) {
    const lead = nx.start.getTime() - now;
    const left = today.filter((e) => e.start.getTime() > now && e !== nx).length;
    return {
        mode: "next",
        color: nx.color,
        title: Fmt.short(nx.title),
        when: lead <= 3 * 3600000 ? Fmt.rel(lead) : qsTrId("glances.glance.at").arg(Fmt.hm(nx.start)),
        rest: left ? qsTrId("glances.glance.nToday", left) : qsTrId("glances.glance.lastToday"),
        event: nx,
        invite: !!nx.invite,
    };
}

function restModel(cal, now) {
    const ad = cal.today.filter((e) => untimed(e) && live(e));
    const more = ad.length - 1;
    if (ad.length)
        return {
            mode: "allday",
            glyph: ad[0].calendarGlyph || "",
            glyphColor: ad[0].color,
            title: ad[0].title,
            when: qsTrId("glances.glance.allDay"),
            rest: more ? qsTrId("glances.glance.nNoTimes", more) : qsTrId("glances.glance.noTimesToday"),
            event: ad[0],
        };
    const had = cal.today.some((e) => !untimed(e));
    return {
        mode: "empty",
        hollow: true,
        title: had ? qsTrId("glances.glance.freeTheRestOfThe") : qsTrId("glances.glance.nothingToday"),
        rest: tomorrowLine(cal),
    };
}

// { mode, color, hollow, glyph, glyphColor, title, when, rest, progress, event, invite }
function glance(cal, now) {
    const title = qsTrId("glances.glance.calendar");
    if (cal.status === "signedOut")
        return { mode: "signedOut", glyph: "account", title, when: qsTrId("glances.glance.connectAccount") }; // i18n: not text
    if (cal.status === "loading")
        return { mode: "loading", glyph: "sync", title, rest: qsTrId("glances.glance.syncing") }; // i18n: not text
    const call = inCall(cal, now);
    if (call)
        return {
            mode: "call",
            title: Fmt.short(call.event.title),
            when: qsTrId("glances.glance.inCall").arg(callElapsed(call, now)),
        };
    const cur = current(cal, now);
    if (cur)
        return {
            mode: "meeting",
            color: cur.color,
            title: Fmt.short(cur.title),
            when: qsTrId("glances.glance.now"),
            rest: qsTrId("glances.glance.ends").arg(Fmt.rel(cur.end.getTime() - now)),
            progress: (now - cur.start.getTime()) / (cur.end.getTime() - cur.start.getTime()),
            event: cur,
        };
    const today = timed(cal.today).filter((e) => e.end.getTime() > now);
    const nx = today.find((e) => e.start.getTime() > now);
    return nx ? nextModel(nx, today, now) : restModel(cal, now);
}

// The next timed meeting with a link not ended, or null.
function nextMeet(cal, now) {
    return timed(cal.today.concat(cal.tomorrow)).find((e) => Fmt.isMeet(e) && e.end.getTime() > now) || null;
}

// The bubble mini: { glyph ("account"|"check"), dot, text, call, alert }.
function mini(cal, now) {
    if (cal.status === "signedOut") return { glyph: "account" }; // i18n: not text
    const call = inCall(cal, now);
    if (call) return { call: true, text: callElapsed(call, now) };
    const meet = nextMeet(cal, now);
    if (meet) {
        const lead = meet.start.getTime() - now;
        const text = lead > 0 ? Fmt.clock(lead) : qsTrId("glances.glance.now");
        if (lead <= 10 * MIN) return { dot: meet.color, text, alert: lead <= 2 * MIN && lead > -3 * MIN };
    }
    const nx = timed(cal.today).find((e) => e.start.getTime() > now);
    if (nx) return { text: Fmt.hm(nx.start) };
    const cur = current(cal, now);
    if (cur) return { dot: cur.color, text: qsTrId("glances.glance.now") };
    return { glyph: "check" }; // i18n: not text
}
