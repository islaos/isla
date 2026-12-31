// Deleting an event from the view: at once with an Undo toast, or through the sheet when guests or a series are involved.
.pragma library
.import "targets.js" as Targets

// The event the selection moves to: the next one that day, else the last.
function nextAfter(store, ev) {
    const list = store.eventsOn(ev.start).filter((x) => x.id !== ev.id);
    return list.find((x) => x.start >= ev.start) || list[list.length - 1] || null;
}

// A single event with no guests to tell goes at once; a series or guests ask first.
function remove(state, store) {
    const ev = state.selected;
    if (!ev || ev.readOnly) return;
    const guests = (ev.attendees || []).filter((p) => !p.self).length;
    const organizer = (ev.attendees || []).length === 0 || ev.attendees.some((p) => p.self && p.organizer);
    if (ev.recurring || (organizer && guests > 0) || !organizer)
        state.openSheet("delete", {
            event: ev,
        });
    else run(state, store, ev, "instance", false, null);
}

// Deletes through the store, moves the selection to the neighbour and toasts with Undo.
function run(state, store, ev, scope, notify, done) {
    const next = nextAfter(store, ev);
    store.remove(ev.id, scope, notify, (ok, result) => {
        if (done) done(ok);
        if (!ok) return;
        state.closeSheet();
        state.select(next ? next.id : "");
        state.toast(
            notify ? qsTrId("calendar.deleting.eventDeletedGuestsNotified") : qsTrId("calendar.deleting.eventDeleted"),
            qsTrId("calendar.deleting.undo"),
            () =>
                store.undo(result.undo, (undone, back) => {
                    if (undone && back) Targets.selectWhenReady(store, state, back.id);
                })
        );
    });
}
