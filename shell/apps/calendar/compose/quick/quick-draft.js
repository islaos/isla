// The event drafts a quick add hands to the store (build) and to the full form (more), from the parsed sentence.
.pragma library

function build(parsed, range, calendar, meet) {
    return {
        title: parsed.title || "New event", // i18n: not text
        start: range.start,
        end: range.end,
        allDay: range.allDay,
        calendarId: calendar ? calendar.id : "",
        location: "",
        description: "",
        meet: meet,
        guests: [],
        reminder: range.allDay ? -1 : null,
        recurrence: [],
        notify: false,
    };
}

function more(parsed, range, calendar, meet) {
    const d = {
        title: parsed.title,
        allDay: parsed.allDay,
        calendarId: calendar ? calendar.id : "",
        meet: meet,
    };
    if (parsed.day) d.day = parsed.day;
    if (range && !range.allDay) {
        d.start = range.start;
        d.end = range.end;
    }
    return d;
}
