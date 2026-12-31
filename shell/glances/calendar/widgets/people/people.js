// Attendee helpers of the calendar widgets: the other attendees, RSVP counts and summary, initials, hue and first name.
.pragma library

// The other attendees (me excluded).
function others(e) {
    return (e && e.attendees ? e.attendees : []).filter((a) => !a.self);
}

function count(e, response) {
    return others(e).filter((a) => a.response === response).length;
}

// "4 accepted · 1 maybe · 1 declined · 2 no reply".
function rsvpSummary(e) {
    const bits = [];
    const a = count(e, "accepted"),
        t = count(e, "tentative"),
        d = count(e, "declined"),
        q = count(e, "needsAction");
    if (a) bits.push(qsTrId("glances.people.nAccepted", a));
    if (t) bits.push(qsTrId("glances.people.nMaybe", t));
    if (d) bits.push(qsTrId("glances.people.nDeclined", d));
    if (q) bits.push(qsTrId("glances.people.nNoReply", q));
    return bits.join(" · ");
}

function initials(name) {
    return (name || "?")
        .split(" ")
        .filter(Boolean)
        .slice(0, 2)
        .map((w) => w[0])
        .join("")
        .toUpperCase();
}

// A stable hue per name for the initials discs.
function hueOf(name) {
    let x = 0;
    for (const ch of name || "") x = (x * 31 + ch.codePointAt(0)) % 360;
    return x;
}

function first(name) {
    return (name || "").split(" ")[0];
}
