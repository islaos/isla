// The calendar banners' copy and icon (the mock's parts/live/notify.js): reminder and invite texts, the tinted glyph tile as SVG.
.pragma library

.import "../core/dates.js" as Dates

const MIN = 60000;
const GLYPHS = {
    "map_marker_outline": 0xF07D9,
    "alarm": 0xF0020,
    "email_outline": 0xF01F0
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
    const org = e.organizer && e.organizer.name ? e.organizer.name : "Someone";
    return Dates.dateShort(e.start) + " · " + Dates.hm(e.start) + " to " + Dates.hm(e.end) + " · " + org + " invited " + e.invitedAs;
}

// The banner's 40 px picture: the glyph in the calendar colour on the
// island's quiet fill, as Artwork draws its own tiles.
function iconSvg(glyphName, color, fill, font) {
    const cp = (GLYPHS[glyphName] || GLYPHS.alarm).toString(16).toUpperCase();
    return "<svg xmlns='http://www.w3.org/2000/svg' width='40' height='40' viewBox='0 0 40 40'>" + "<rect width='40' height='40' rx='10' fill='" + fill + "'/>" + "<text x='20' y='27' text-anchor='middle' font-family='" + font + "' font-size='19' fill='" + color + "'>&#x" + cp + ";</text></svg>";
}

// When each popup reminder of `e` fires: [{ key, at }].
function fireTimes(e) {
    return e.reminders.map(m => ({
                key: e.id + ":" + m + ":" + (+e.start),
                at: e.start - m * MIN
            }));
}
