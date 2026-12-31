// The store's writes: RSVP, create, update, move, remove and undo through the helper, shown at once and toasted with the mock's copy.
import QtQuick
import qs.services.demo
import "../core/dates.js" as Dates
import "lib/writes.js" as Wr

// Each write calls cb(ok, result): the saved Event (the island's shape),
// { undo } for remove, or { error, message } on failure. On success the
// event is patched into its snapshot (the sync after the write confirms
// it) and `store.saved(text)` carries the toast. In demo mode nothing is
// written (the events on screen are invented): every write fails with
// { error: "demo" } and toasts so.
QtObject {
    id: writes

    // CalendarStore: find, account, calendar, defaultCalendar, saved().
    required property var store
    required property var core
    required property var model

    function blocked(cb) {
        if (!Demo.active)
            return false;
        const text = qsTrId("calendar.calendarWrites.notSavedDemoModeIs");
        store.saved(text);
        if (cb)
            cb(false, {
                error: "demo",
                message: text
            });
        return true;
    }

    function send(cmd, args, cb, done) {
        core.request(cmd, args, (ok, result, message) => {
            if (!ok) {
                if (cb)
                    cb(false, {
                        error: result,
                        message: message
                    });
                return;
            }
            const out = done(result);
            if (cb)
                cb(true, out);
        });
    }

    // The patched event in the island's shape.
    function land(raw) {
        model.patch(raw);
        return model.shapeOne(raw);
    }

    function rsvp(eventId, response, comment, accountId, cb, text) {
        const e = store.find(eventId);
        if (blocked(cb))
            return;
        if (!e)
            return cb && cb(false, {
                error: "notFound",
                message: ""
            });
        const account = accountId || e.accountId;
        const args = {
            account: account,
            calendar: Wr.answerCalendar(e, account, store.calendars),
            event: e.id,
            response: response
        };
        if (comment)
            args.comment = comment;
        const acc = store.account(account);
        send("rsvp", args, cb, r => {
            if (text !== false)
                store.saved(text || (comment ? qsTrId("calendar.calendarWrites.replySentWithNote") : qsTrId("calendar.calendarWrites.replySent")).arg(Dates.rsvpLabel(response)).arg(acc ? acc.label : ""));
            return land(r.event);
        });
    }

    function create(draft, cb) {
        const cal = store.calendar(draft.calendarId) || store.defaultCalendar();
        if (blocked(cb))
            return;
        if (!cal)
            return cb && cb(false, {
                error: "invalid",
                message: "no calendar" // i18n: not text
            });
        const guests = (draft.guests || []).length;
        send("create", {
            account: cal.accountId,
            calendar: cal.id,
            draft: Wr.wire(draft),
            meet: !!draft.meet,
            notify: draft.notify !== false
        }, cb, r => {
            const bits = [qsTrId("calendar.calendarWrites.savedTo").arg(Wr.calLabel(cal, store.account(cal.accountId)))];
            if (draft.meet)
                bits.push(qsTrId("calendar.calendarWrites.meetLinkCreated"));
            if (guests)
                bits.push(guests === 1 ? qsTrId("calendar.calendarWrites.inviteSent") : qsTrId("calendar.calendarWrites.nInviteSSent", guests));
            store.saved(bits.join(" · "));
            return land(r.event);
        });
    }

    function update(eventId, draft, scope, cb) {
        edits.update(eventId, draft, scope, cb);
    }
    function move(eventId, calendarId, cb) {
        edits.move(eventId, calendarId, cb);
    }
    function remove(eventId, scope, notify, cb) {
        edits.remove(eventId, scope, notify, cb);
    }

    function undo(token, cb) {
        if (blocked(cb))
            return;
        send("restore", {
            undo: token
        }, cb, r => {
            store.saved(qsTrId("calendar.calendarWrites.eventRestored"));
            return land(r.event);
        });
    }

    // The scope-aware edits (split out to keep this file short).
    readonly property QtObject editor: CalendarEdits {
        id: edits

        host: writes
        store: writes.store
        model: writes.model
    }
}
