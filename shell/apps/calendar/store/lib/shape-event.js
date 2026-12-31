// Turns the helper's events (PROTOCOL.md) into the island's event shape (docs/calendar-provider.md).
.pragma library

// A timed event this long is a block of the day or the week (a reminder
// left on the calendar, a whole-day block), not something to attend.
const LONG_MS = 8 * 3600000;

function person(p) {
    return {
        name: p.displayName || p.email,
        email: p.email,
        avatar: "",
        self: !!p.self,
    };
}

function popupMinutes(e, cal) {
    const r = e.reminders || {};
    if (r.useDefault) return cal.defaultReminders.slice();
    return (r.overrides || []).filter((o) => o.method === "popup").map((o) => o.minutes);
}

function attendee(a) {
    return Object.assign(person(a), {
        response: a.responseStatus || "needsAction",
        organizer: !!a.organizer,
        optional: !!a.optional,
        comment: a.comment || "",
    });
}

// meetUrl, meetCode, meetSource ("" without a call).
function meetFields(meet) {
    return {
        meetUrl: meet ? meet.uri : "",
        meetCode: meet ? meet.code : "",
        meetSource: meet ? meet.source : "",
    };
}

// The helper names an untitled event itself, in English (view/item.rs).
function untitled(title) {
    return !title || title === "(No title)"; // i18n: not text
}

// One event in the provider's shape (overlaps filled from the helper's
// view, CalendarDerived). `long`: timed and 8 h or more, shown with the
// all-day events.
function event(e, cal, account) {
    const me = (e.attendees || []).find((a) => a.self);
    const organizer = person(e.organizer || {});
    return Object.assign(
        {
            id: e.id,
            title: untitled(e.title) ? qsTrId("calendar.shapeEvent.noTitle") : e.title,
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
            free: e.transparency === "transparent",
            recurring: !!e.recurringEventId,
            recurringEventId: e.recurringEventId || "",
            recurrence: e.recurrence || [],
            recurrenceText: e.recurrenceText || "",
            reminders: popupMinutes(e, cal),
            overlaps: [],
        },
        meetFields(e.meet)
    );
}
