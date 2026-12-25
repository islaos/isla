// The live activity's replies: decline, "N min late" and the overlap choice, as RSVPs and toasts on `store` (CalendarStore).
.pragma library
.import "../core/dates.js" as Dates

// No to the invitation `e`, and the activity forgets it.
function decline(store, e, id, note) {
    store.liveOp("decline", {
        event: id,
    });
    store.rsvp(
        id,
        "declined",
        note || "",
        "",
        null,
        e ? "Reply sent: No (" + e.accountLabel + ")" + (note ? ' · "' + note + '"' : "") : ""
    );
}

// The note to the organizer of `e` (response kept).
function late(store, e, id, minutes) {
    const org = e.organizer;
    const who = org && !org.self ? Dates.first(org.name) : "the organizer";
    store.rsvp(
        id,
        e.response,
        "Running " + minutes + " min late",
        "",
        null,
        "Told " + who + ": running " + minutes + " min late"
    );
}

// Stay in `keep` (accepted when invited) and say no to `drop`.
function resolveOne(store, keep, drop, note) {
    if (keep.invite) store.rsvp(keep.id, "accepted", "", "", null, false);
    const text =
        keep.start <= drop.start
            ? "Reply sent: No to " + Dates.nick(drop.title) + " (" + drop.accountLabel + ")"
            : "Staying in " + Dates.nick(keep.title) + " · No to " + Dates.nick(drop.title);
    store.rsvp(drop.id, "declined", note || "", "", null, text);
}

// The overlap choice `id` over the meeting `m`'s two options.
function choose(store, m, id, note) {
    const [a, b] = m.options;
    store.liveOp("choose", {
        a: a.id,
        b: b.id,
        pick: id,
    });
    if (id === "both") store.saved("Switch set: " + Dates.nick(b.title) + " at " + Dates.hm(b.start));
    else if (id !== "later") resolveOne(store, id === b.id ? b : a, id === b.id ? a : b, note);
}
