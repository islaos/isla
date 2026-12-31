// The calendar banners' copy and icon (the mock's parts/live/notify.js): reminder and invite texts, the tinted glyph tile as SVG.
.pragma library

.import "../core/dates.js" as Dates
.import "../../../services/i18n/fill.js" as Fill

const MIN = 60000;
const GLYPHS = {
    map_marker_outline: 0xf07d9,
    alarm: 0xf0020,
    email_outline: 0xf01f0,
};

// A location's first two comma parts: the street and number, not the room.
function place(location) {
    return location ? location.split(",").slice(0, 2).join(",").trim() : "";
}

// Reminder body: "in 30 min · <street, number>".
function reminderBody(e, now) {
    return Dates.rel(e.start - now) + (e.location ? " · " + place(e.location) : "");
}

// Invite body: "Thu, Oct 8 · 12:00 to 13:30 · Renata Ayres invited voce@trabalho.example".
function inviteBody(e) {
    const org = e.organizer && e.organizer.name ? e.organizer.name : qsTrId("calendar.notices.someone");
    const parts = [Dates.dateShort(e.start), Dates.hm(e.start), Dates.hm(e.end), org, e.invitedAs];
    return Fill.fill(qsTrId("calendar.notices.toInvited"), parts);
}

// The banner's 40 px picture: the glyph in the calendar colour on the
// island's quiet fill, as Artwork draws its own tiles.
function iconSvg(glyphName, color, fill, font) {
    const cp = (GLYPHS[glyphName] || GLYPHS.alarm).toString(16).toUpperCase();
    return (
        "<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40' viewBox='0 0 40 40'>" + // i18n: not text
        "<rect width='40' height='40' rx='10' fill='" + // i18n: not text
        fill +
        "'/>" +
        "<text x='20' y='27' text-anchor='middle' font-family='" + // i18n: not text
        font +
        "' font-size='19' fill='" + // i18n: not text
        color +
        "'>&#x" +
        cp +
        ";</text></svg>"
    );
}

// When each popup reminder of `e` fires: [{ key, at }].
function fireTimes(e) {
    return e.reminders.map((m) => ({
        key: e.id + ":" + m + ":" + +e.start,
        at: e.start - m * MIN,
    }));
}

// The notify-send line for one banner: writes the icon svg once, then runs `notify-send` with the actions.
function command(ic, actions, summary, body) {
    const args = [
        "notify-send",
        "--app-name=Calendar", // i18n: not text
        "--hint=string:desktop-entry:isla-calendar",
        "--icon=" + ic.path,
        "--action=default=" + qsTrId("calendar.notices.open"),
    ];
    for (const [key, label] of actions) args.push("--action=" + key + "=" + label);
    return [
        "sh",
        "-c",
        'mkdir -p "$(dirname "$1")" && [ -s "$1" ] || printf \'%s\' "$2" > "$1"; shift 2; exec "$@"', // i18n: not text
        "sh",
        ic.path,
        ic.svg,
    ].concat(args, ["--", summary, body]);
}

// The reminder banner's two buttons: Maps (or Open) and Snooze.
function reminderActions(e) {
    return [
        e.location ? ["maps", qsTrId("calendar.notices.openInMaps")] : ["open", qsTrId("calendar.notices.open")],
        ["snooze", qsTrId("calendar.notices.snooze10Min")],
    ]; // i18n: not text
}

// Marks in `fired` the reminders of `soon` due in (covered, now]; { due: [events], next: the next time one is due or 0 }.
function scan(soon, covered, now, fired) {
    const due = [];
    let next = 0;
    for (const e of soon)
        for (const f of fireTimes(e)) {
            if (f.at > covered && f.at <= now && !fired[f.key]) {
                fired[f.key] = true;
                due.push(e);
            } else if (f.at > now && (!next || f.at < next)) {
                next = f.at;
            }
        }
    return {
        due: due,
        next: next,
    };
}

// Reminders are for events without a call link that are not declined (meetings get the live activity).
function due(e) {
    return !e.meetUrl && e.response !== "declined" && e.reminders.length > 0;
}
