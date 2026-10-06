// The store's writes: RSVP, create, update, remove and undo through the helper, shown at once and toasted with the mock's copy.
import QtQuick
import qs.services.demo
import "../core/dates.js" as Dates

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
        const text = "Not saved: demo mode is on";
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

    // "Family (Personal)", or just "Work" when the names match.
    function calLabel(cal) {
        const acc = store.account(cal.accountId);
        return !acc || cal.name === acc.label ? cal.name : cal.name + " (" + acc.label + ")";
    }

    // The calendar an account answers from: the event's own, or the
    // account's primary one when another invited account answers.
    function answerCalendar(e, accountId) {
        if (accountId === e.accountId)
            return e.calendarId;
        const primary = store.calendars.find(c => c.accountId === accountId && c.primary);
        return primary ? primary.id : e.calendarId;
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
            calendar: answerCalendar(e, account),
            event: e.id,
            response: response
        };
        if (comment)
            args.comment = comment;
        const acc = store.account(account);
        send("rsvp", args, cb, r => {
            if (text !== false)
                store.saved(text || "Reply sent: " + Dates.RSVP_LABEL[response] + " (" + (acc ? acc.label : "") + ")" + (comment ? " · with note" : ""));
            return land(r.event);
        });
    }

    // The helper's draft from the island's: only the fields given.
    function wire(d) {
        const out = {};
        for (const k of ["title", "allDay", "location", "description", "recurrence"])
            if (d[k] !== undefined)
                out[k] = d[k];
        if (d.start !== undefined)
            out.start = +d.start;
        if (d.end !== undefined)
            out.end = +d.end;
        if (d.guests !== undefined)
            out.attendees = d.guests;
        if (d.reminder !== undefined)
            out.reminders = d.reminder === null ? null : d.reminder < 0 ? [] : [d.reminder];
        return out;
    }

    function create(draft, cb) {
        const cal = store.calendar(draft.calendarId) || store.defaultCalendar();
        if (blocked(cb))
            return;
        if (!cal)
            return cb && cb(false, {
                error: "invalid",
                message: "no calendar"
            });
        const guests = (draft.guests || []).length;
        send("create", {
            account: cal.accountId,
            calendar: cal.id,
            draft: wire(draft),
            meet: !!draft.meet,
            notify: draft.notify !== false
        }, cb, r => {
            const bits = ["Saved to " + calLabel(cal)];
            if (draft.meet)
                bits.push("Meet link created");
            if (guests)
                bits.push(guests === 1 ? "invite sent" : guests + " invites sent");
            store.saved(bits.join(" · "));
            return land(r.event);
        });
    }

    function update(eventId, draft, scope, cb) {
        const e = store.find(eventId);
        if (blocked(cb))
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
            draft: wire(draft),
            scope: scope || "instance",
            notify: !!draft.notify
        };
        if (draft.meet !== undefined)
            args.meet = !!draft.meet;
        const what = {
            instance: e.recurring ? "Only this event changed" : "Event changed",
            following: "This and following events changed",
            all: "All events changed"
        }[args.scope];
        send("update", args, cb, r => {
            store.saved(what + (args.notify ? " · guests notified" : ""));
            return land(r.event);
        });
    }

    // The events a removal reaches, for the local drop.
    function reach(e, scope) {
        if (!e.recurring || scope === "instance")
            return [e];
        return store.events.filter(x => x.recurringEventId === e.recurringEventId && (scope === "all" || x.start >= e.start));
    }

    function remove(eventId, scope, notify, cb) {
        const e = store.find(eventId);
        if (blocked(cb))
            return;
        if (!e)
            return cb && cb(false, {
                error: "notFound",
                message: ""
            });
        const gone = reach(e, scope || "instance");
        send("remove", {
            account: e.accountId,
            calendar: e.calendarId,
            event: e.id,
            scope: scope || "instance",
            notify: !!notify
        }, cb, r => {
            for (const x of gone)
                model.drop(x.id, x.accountId);
            store.saved((gone.length > 1 ? gone.length + " events deleted" : "Event deleted") + (notify ? " · guests notified" : ""));
            return {
                undo: r.undo
            };
        });
    }

    function undo(token, cb) {
        if (blocked(cb))
            return;
        send("restore", {
            undo: token
        }, cb, r => {
            store.saved("Event restored");
            return land(r.event);
        });
    }
}
