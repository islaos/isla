// The live meeting object the island shows: its change key and the helper's `live` meeting turned into events.
.pragma library

// The key that changes whenever the shown meeting does (`revision` is the store's).
function keyOf(revision, m) {
    if (!m) return "";
    const ids = (list) => (list || []).map((e) => e.id).join(",");
    return [
        revision,
        m.event.id,
        m.phase,
        m.joinedAt,
        m.endedAt,
        m.switchTo ? m.switchTo.event.id : "",
        ids(m.options),
    ].join("|");
}

// The helper's options as events, or null when any of them is gone.
function optionsOf(w, eventOf) {
    if (!w.options) return null;
    const options = w.options.map(eventOf);
    return options.every((x) => x) ? options : null;
}

// The meeting to switch to, as { event, at }, or null.
function switchOf(w, eventOf) {
    const to = w.switchTo ? eventOf(w.switchTo.event) : null;
    return to ? { event: to, at: w.switchTo.at } : null;
}

// The island's meeting for the helper's `w` (or null), with `eventOf(key)` finding each event.
function meetingOf(w, eventOf) {
    const e = w ? eventOf(w.event) : null;
    if (!e) return null;
    return {
        event: e,
        phase: w.phase,
        options: optionsOf(w, eventOf),
        joinedAt: w.joinedAt,
        endedAt: w.endedAt,
        switchTo: switchOf(w, eventOf),
    };
}
