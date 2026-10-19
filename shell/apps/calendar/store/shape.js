// Turns the helper's accounts, calendars and events (PROTOCOL.md) into the island's shapes (docs/calendar-provider.md).
.pragma library

const GLYPHS = {
    "briefcase_outline": 0xF0814,
    "account_outline": 0xF0013,
    "account_multiple": 0xF000E,
    "home_outline": 0xF06A1,
    "cake": 0xF00EB,
    "star_outline": 0xF04D2,
    "cal_blank": 0xF00EE
};

// A timed event this long is a block of the day or the week (a reminder
// left on the calendar, a whole-day block), not something to attend.
const LONG_MS = 8 * 3600000;

function glyph(name) {
    return String.fromCodePoint(GLYPHS[name] || GLYPHS.cal_blank);
}

function isGmail(email) {
    return /@(gmail|googlemail)\.com$/i.test(email);
}

// Accounts in the helper's order, with Isla's own choices (`prefs`:
// connected, hidden, defaultId, labels {id: {label, glyph}}). The first
// Workspace account is "Work", the first Gmail one "Personal", others
// the address' user.
function accounts(raw, prefs) {
    const used = {};
    const list = raw.map(a => {
        const own = prefs.labels[a.id] || {};
        const work = a.kind === "workspace";
        const base = work ? "Work" : isGmail(a.email) ? "Personal" : "";
        const label = own.label || (base && !used[base] ? base : a.email.split("@")[0]);
        used[label] = true;
        const glyphName = own.glyph || (work ? "briefcase_outline" : "account_outline");
        return {
            id: a.id,
            email: a.email,
            kind: a.kind,
            label: label,
            glyph: glyph(glyphName),
            glyphName: glyphName,
            connected: prefs.connected.includes(a.id),
            hidden: prefs.hidden.includes(a.id),
            isDefault: false,
            state: a.state || "ok",
            reason: a.reason || "",
            syncedAt: a.syncedAt ? new Date(a.syncedAt) : null,
            ics: !!a.ics
        };
    });
    const on = list.filter(a => a.connected);
    const def = on.find(a => a.id === prefs.defaultId) || on.find(a => a.kind === "workspace") || on[0];
    if (def)
        def.isDefault = true;
    return list;
}

function calendarGlyph(c, account) {
    if (c.primary)
        return account.glyphName;
    if (/#contacts@|birthday/i.test(c.id) || /^(anivers|birthdays)/i.test(c.name))
        return "cake";
    if (/#holiday@/i.test(c.id) || /^(feriados|holidays)/i.test(c.name))
        return "star_outline";
    return "cal_blank";
}

// One calendar; `legible` makes a hue legible on the theme
// (Theme.legibleTint), `prefs` has colors {id: hex}
// and shown {id: bool} (Isla's eye toggles over Google's own checkbox).
function calendar(c, account, prefs, legible) {
    const own = prefs.colors[c.id] || "";
    const writable = (c.accessRole === "owner" || c.accessRole === "writer") && account.state === "ok";
    const shown = prefs.shown[c.id];
    return {
        id: c.id,
        accountId: account.id,
        name: c.name,
        color: String(legible(own || c.color)),
        googleColor: c.color,
        accessRole: c.accessRole,
        primary: !!c.primary,
        visible: shown === undefined ? c.selected !== false : shown,
        writable: writable,
        readOnly: !writable,
        glyph: glyph(calendarGlyph(c, account)),
        defaultReminders: (c.defaultReminders || []).filter(r => r.method === "popup").map(r => r.minutes)
    };
}

function person(p) {
    return {
        name: p.displayName || p.email,
        email: p.email,
        avatar: "",
        self: !!p.self
    };
}

function popupMinutes(e, cal) {
    const r = e.reminders || {};
    if (r.useDefault)
        return cal.defaultReminders.slice();
    return (r.overrides || []).filter(o => o.method === "popup").map(o => o.minutes);
}

function attendee(a) {
    return Object.assign(person(a), {
        response: a.responseStatus || "needsAction",
        organizer: !!a.organizer,
        optional: !!a.optional,
        comment: a.comment || ""
    });
}

// meetUrl, meetCode, meetSource ("" without a call).
function meetFields(meet) {
    return {
        meetUrl: meet ? meet.uri : "",
        meetCode: meet ? meet.code : "",
        meetSource: meet ? meet.source : ""
    };
}

// One event in the provider's shape (overlaps filled by `merge`). `long`:
// timed and 8 h or more, shown with the all-day events.
function event(e, cal, account) {
    const me = (e.attendees || []).find(a => a.self);
    const organizer = person(e.organizer || {});
    return Object.assign({
        id: e.id,
        title: e.title || "(No title)",
        start: new Date(e.start),
        end: new Date(e.end),
        allDay: !!e.allDay,
        long: !e.allDay && e.end - e.start >= LONG_MS,
        calendar: cal.name,
        calendarId: cal.id,
        calendarGlyph: cal.glyph,
        color: cal.color,
        primary: cal.primary,
        account: account.email,
        accountId: account.id,
        accountLabel: account.label,
        accountGlyph: account.glyph,
        location: e.location || "",
        room: e.room || "",
        description: e.description || "",
        htmlLink: e.htmlLink || "",
        organizer: organizer,
        attendees: (e.attendees || []).map(attendee),
        response: e.myResponse || "accepted",
        invite: e.myResponse === "needsAction" && !organizer.self,
        invitedAs: me ? me.email : account.email,
        readOnly: !!e.readOnly || cal.readOnly,
        focus: e.eventType === "focusTime",
        recurring: !!e.recurringEventId,
        recurringEventId: e.recurringEventId || "",
        recurrence: e.recurrence || [],
        recurrenceText: e.recurrenceText || "",
        reminders: popupMinutes(e, cal),
        overlaps: []
    }, meetFields(e.meet));
}

// Takes part in overlaps (SPEC 7): timed, not long, not declined, not focus time.
function blocks(e) {
    return !e.allDay && !e.long && !e.focus && e.response !== "declined";
}

function dayKey(d) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
}

// Sorted by day, all day first, then start; overlaps filled in.
function merge(events) {
    events.sort((a, b) => dayKey(a.start) - dayKey(b.start) || (b.allDay - a.allDay) || (a.start - b.start) || a.title.localeCompare(b.title));
    const timed = events.filter(blocks).sort((a, b) => a.start - b.start);
    for (let i = 0; i < timed.length; i++) {
        for (let j = i + 1; j < timed.length && timed[j].start < timed[i].end; j++) {
            timed[i].overlaps.push(timed[j].id);
            timed[j].overlaps.push(timed[i].id);
        }
    }
    return events;
}
