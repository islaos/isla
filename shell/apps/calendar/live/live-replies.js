// The live activity's replies: decline, "N min late" and the overlap choice, as RSVPs and toasts on `store` (CalendarStore).
.pragma library
.import "../core/dates.js" as Dates
.import "../../../services/i18n/fill.js" as Fill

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
        e ? qsTr("Reply sent: No (%1)").arg(e.accountLabel) + (note ? ' · "' + note + '"' : "") : ""
    );
}

// The note to the organizer of `e` (response kept).
function late(store, e, id, minutes) {
    const org = e.organizer;
    const who = org && !org.self ? Dates.first(org.name) : qsTr("the organizer");
    store.rsvp(
        id,
        e.response,
        qsTr("Running %1 min late").arg(minutes),
        "",
        null,
        Fill.fill(qsTr("Told %1: running %2 min late"), [who, minutes])
    );
}

// Stay in `keep` (accepted when invited) and say no to `drop`.
function resolveOne(store, keep, drop, note) {
    if (keep.invite) store.rsvp(keep.id, "accepted", "", "", null, false);
    const text =
        keep.start <= drop.start
            ? Fill.fill(qsTr("Reply sent: No to %1 (%2)"), [Dates.nick(drop.title), drop.accountLabel])
            : Fill.fill(qsTr("Staying in %1 · No to %2"), [Dates.nick(keep.title), Dates.nick(drop.title)]);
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
    if (id === "both") store.saved(Fill.fill(qsTr("Switch set: %1 at %2"), [Dates.nick(b.title), Dates.hm(b.start)]));
    else if (id !== "later") resolveOne(store, id === b.id ? b : a, id === b.id ? a : b, note);
}
