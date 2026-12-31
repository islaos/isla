// Saving the event form: a new event is created, an edit goes to the store at once, or asks for its scope (a series) or whether to notify guests first.
.pragma library

.import "../../draft/draft-out.js" as DraftOut
.import "../../targets.js" as Targets

function done(form, store, ok, result) {
    form.busy = false;
    if (ok) Targets.selectWhenReady(store, form.view, result.id);
    else form.error = result && result.message ? result.message : qsTrId("calendar.saving.couldNotSaveRightNow");
}

function run(form, store) {
    if (form.busy) return;
    const f = form.f;
    form.error = "";
    if (f.title.trim() === "") {
        form.tried = true;
        form.focusTitle();
        return;
    }
    if (!f.id) {
        form.busy = true;
        store.create(DraftOut.toCreate(f), (ok, result) => done(form, store, ok, result));
        return;
    }
    const changes = DraftOut.toUpdate(f, form.orig);
    if (Object.keys(changes).length === 0) return form.cancel();
    const source = form.source;
    const guests = (source ? source.attendees || [] : []).filter((p) => !p.self).length;
    if (source && source.recurring)
        // i18n: not text
        return form.view.openSheet("scope", {
            event: source,
            changes: changes,
        });
    if (guests > 0)
        // i18n: not text
        return form.view.openSheet("notify", {
            event: source,
            changes: changes,
        });
    form.busy = true;
    store.update(
        f.id,
        Object.assign(changes, {
            notify: false,
        }),
        "instance",
        (ok, result) => done(form, store, ok, result)
    );
}
