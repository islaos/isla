// pt-BR copy of the detail pane: calendar label, when line, live status pill, reminders, RSVP counts and attendee order.
.pragma library
.import "../../core/dates.js" as Dates

// Stands in while nothing is selected, so the pane's bindings stay valid.
const EMPTY = {
    id: "",
    title: "",
    start: new Date(0),
    end: new Date(0),
    allDay: false,
    calendar: "",
    calendarId: "",
    color: "transparent",
    primary: true,
    account: "",
    accountId: "",
    accountLabel: "",
    accountGlyph: "",
    location: "",
    room: "",
    description: "",
    htmlLink: "",
    meetUrl: "",
    meetCode: "",
    meetSource: "",
    organizer: {
        name: "",
        email: "",
        self: false
    },
    attendees: [],
    response: "accepted",
    invite: false,
    readOnly: true,
    focus: false,
    recurring: false,
    recurringEventId: "",
    recurrence: [],
    recurrenceText: "",
    reminders: [],
    overlaps: []
};

const HOUR = 3600000;

// "Work · Reservations team"; a primary calendar reads as the account alone.
function calLabel(ev) {
    return ev.primary ? ev.accountLabel : ev.accountLabel + " · " + ev.calendar;
}

// "Today, 14:00 to 15:00 · 1h" or "Friday, October 9 · all day".
function when(ev, now) {
    const day = Dates.dayLabel(ev.start, now);
    if (ev.allDay) {
        const n = Math.round((ev.end - ev.start) / 86400000);
        const last = new Date(ev.end.getTime() - 86400000);
        return day + (n > 1 ? " to " + Dates.dateLong(last) : "") + " · all day";
    }
    return day + ", " + Dates.span(ev) + " · " + Dates.dur((ev.end - ev.start) / 60000);
}

// The live pill: { text, kind: "soon" | "now" | "off" }; empty past 6 h ahead.
function status(ev, nowMs) {
    if (!ev || ev.allDay || ev.start.getTime() - nowMs > 6 * HOUR)
        return {
            text: "",
            kind: ""
        };
    if (nowMs < ev.start.getTime())
        return {
            text: Dates.rel(ev.start.getTime() - nowMs),
            kind: "soon"
        };
    if (nowMs < ev.end.getTime())
        return {
            text: "now · ends " + Dates.rel(ev.end.getTime() - nowMs),
            kind: "now"
        };
    return {
        text: "ended",
        kind: "off"
    };
}

// "Reminder 10 min before", "Reminders 10 min and 1h before", "No reminder".
function reminders(ev) {
    const list = ev.reminders || [];
    if (!list.length)
        return "No reminder";
    if (list.length === 1)
        return "Reminder " + Dates.dur(list[0]) + " before";
    return "Reminders " + list.map(Dates.dur).join(" and ") + " before";
}

// "5 yes, 1 maybe, 1 no reply".
function counts(people) {
    const c = {
        "accepted": 0,
        "tentative": 0,
        "declined": 0,
        "needsAction": 0
    };
    for (const p of people)
        c[p.response] = (c[p.response] || 0) + 1;
    const bits = [c.accepted + " yes"];
    if (c.tentative)
        bits.push(c.tentative + " maybe");
    if (c.declined)
        bits.push(c.declined + " no");
    if (c.needsAction)
        bits.push(c.needsAction + " no reply");
    return bits.join(", ");
}

// Organizer first, then me, then the rest in the event's order.
function people(ev) {
    const rank = p => p.organizer ? 0 : p.self ? 1 : 2;
    return (ev.attendees || []).map((p, i) => ({
                p: p,
                i: i
            })).sort((a, b) => rank(a.p) - rank(b.p) || a.i - b.i).map(x => x.p);
}

// The organizer's name for "Invite from X".
function host(ev) {
    const o = (ev.attendees || []).find(p => p.organizer);
    return o ? o.name : (ev.organizer && ev.organizer.name) || "someone";
}

// The RSVP footer shows when I am a guest, not the organizer.
function answerable(ev) {
    const list = ev.attendees || [];
    return list.some(p => p.self) && !list.some(p => p.self && p.organizer);
}

// "meet.google.com/rfn-hqxa-bne".
function meetLabel(url) {
    return String(url || "").replace(/^https?:\/\//, "").replace(/\?.*$/, "");
}
