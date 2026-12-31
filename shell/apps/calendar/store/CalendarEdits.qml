// The store's edits to an existing event: update by scope, move to another calendar, remove by scope. Reached through CalendarWrites.
import QtQuick
import "lib/writes.js" as Wr

// Same contract as CalendarWrites: each calls cb(ok, result), shows the
// change at once through `host.land` and toasts through `store.saved`.
QtObject {
    id: edits

    // CalendarWrites (blocked, send, land), the CalendarStore and the CalendarModel.
    required property var host
    required property var store
    required property var model

    function update(eventId, draft, scope, cb) {
        const e = store.find(eventId);
        if (host.blocked(cb))
            return;
        if (!e)
            return cb && cb(false, {
                error: "notFound",
                message: ""
            });
        const args = {
            account: e.accountId,
            calendar: e.calendarId,
            event: e.id,
            draft: Wr.wire(draft),
            scope: scope || "instance",
            notify: !!draft.notify
        };
        if (draft.meet !== undefined)
            args.meet = !!draft.meet;
        const what = {
            instance: e.recurring ? qsTrId("calendar.calendarEdits.onlyThisEventChanged") : qsTrId("calendar.calendarEdits.eventChanged"),
            following: qsTrId("calendar.calendarEdits.thisAndFollowingEventsChanged"),
            all: qsTrId("calendar.calendarEdits.allEventsChanged")
        }[args.scope];
        host.send("update", args, cb, r => {
            store.saved(args.notify ? qsTrId("calendar.calendarEdits.guestsNotified").arg(what) : what);
            return host.land(r.event);
        });
    }

    // Moves the event (its whole series) to another calendar of its account.
    function move(eventId, calendarId, cb) {
        const e = store.find(eventId);
        const cal = store.calendar(calendarId);
        if (host.blocked(cb))
            return;
        if (!e || !cal || cal.accountId !== e.accountId || cal.readOnly)
            return cb && cb(false, {
                error: "invalid",
                message: ""
            });
        host.send("move", {
            account: e.accountId,
            calendar: e.calendarId,
            event: e.id,
            destination: cal.id
        }, cb, r => {
            store.saved(qsTrId("calendar.calendarEdits.movedTo").arg(Wr.calLabel(cal, store.account(cal.accountId))));
            return host.land(r.event);
        });
    }

    function remove(eventId, scope, notify, cb) {
        const e = store.find(eventId);
        if (host.blocked(cb))
            return;
        if (!e)
            return cb && cb(false, {
                error: "notFound",
                message: ""
            });
        const gone = Wr.reach(e, scope || "instance", store.events);
        host.send("remove", {
            account: e.accountId,
            calendar: e.calendarId,
            event: e.id,
            scope: scope || "instance",
            notify: !!notify
        }, cb, r => {
            for (const x of gone)
                model.drop(x.id, x.accountId);
            const what = gone.length > 1 ? qsTrId("calendar.calendarEdits.nEventSDeleted", gone.length) : qsTrId("calendar.calendarEdits.eventDeleted");
            store.saved(notify ? qsTrId("calendar.calendarEdits.guestsNotified").arg(what) : what);
            return {
                undo: r.undo
            };
        });
    }
}
