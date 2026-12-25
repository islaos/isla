pragma Singleton

// The calendar's data service: runs isla-calendar, keeps accounts, calendars and the merged events, answers queries and writes.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.island
import qs.services.system
import qs.services.state
import qs.apps.calendar.store
import qs.apps.calendar.store.dev
import "store/lib/queries.js" as Queries

// Every calendar view (the app, the accounts cards) reads and acts through
// this singleton; the island's provider (qs.services.calendar) is filled
// from it by qs.apps.calendar.live. The helper speaks
// packages/isla-calendar/PROTOCOL.md; events have the shape of
// docs/calendar-provider.md. Bind to `revision` to re-read the queries.
Singleton {
    id: root

    readonly property bool available: helper.available
    // Started and not given up on: the island shows the calendar (its
    // loading skeletons too) while this holds, restarts included.
    readonly property bool active: helper.allowed && helper.wanted && !helper.failed
    readonly property bool fake: db.fake
    readonly property string status: db.status
    readonly property var notice: db.notice
    readonly property var offlineSince: db.offline && db.offlineSince > 0 ? new Date(db.offlineSince) : null
    readonly property var syncedAt: Queries.syncedAt(db.accounts)
    readonly property var accounts: db.accounts
    readonly property var connected: db.connected
    readonly property var calendars: db.calendars
    readonly property var events: db.events
    readonly property int revision: db.revision
    // The helper's derived view (PROTOCOL.md, "View"): today's and
    // tomorrow's events (all day first, then by start), the next one
    // (timed, not long, not declined, not ended), and the live meeting
    // as keys ({ meeting, joinable }, for LiveCalendar).
    readonly property var today: db.derived.today
    readonly property var tomorrow: db.derived.tomorrow
    readonly property var nextEvent: db.derived.nextEvent
    readonly property var liveState: IslaState.appsEnabled.calendar ? db.derived.live : null
    readonly property var palette: Queries.palette
    // Any island not at rest (a view, an app, a card open): sync faster.
    readonly property int pollSeconds: Decks.all.some(d => d.busy) ? 120 : 300

    readonly property bool refreshing: refresher.refreshing

    signal inviteArrived(var event)
    // Toast copy after a write ("Saved to Work · Meet link created").
    signal saved(string text)
    // join() opened a call (LiveCalendar enters the call phase).
    signal joined(string eventId)
    // devReset(): live state and notices start over.
    signal resetting

    function start() {
        helper.wanted = true;
    }

    function eventsOn(date) {
        return db.derived.on(date);
    }
    function eventsBetween(from, to) {
        return IslaState.appsEnabled.calendar ? db.derived.between(from, to) : [];
    }
    function find(id) {
        return IslaState.appsEnabled.calendar ? events.find(e => e.id === id) ?? null : null;
    }
    function byKey(key) {
        return db.derived.byKey[key] ?? null;
    }
    function liveOp(op, args) {
        helper.request("live", Object.assign({
            op: op
        }, args || {}), null);
    }
    function conflicts(event) {
        return event ? Queries.conflicts(eventsBetween(event.start, event.end), event) : [];
    }
    function freeAfter(date) {
        return Queries.freeAfter(eventsOn(date));
    }
    function search(query) {
        return Queries.search(events, query, Clock.ms());
    }
    function guests(accountId) {
        return db.guests(accountId);
    }
    function account(id) {
        return accounts.find(a => a.id === id) ?? null;
    }
    function calendar(id) {
        return calendars.find(c => c.id === id) ?? null;
    }
    // New events go to the default account's primary calendar.
    function defaultCalendar() {
        return Queries.defaultCalendar(connected, calendars);
    }

    // Makes sure [from, to) is synced; the snapshot that follows brings it.
    function widen(from, to) {
        if (!Queries.covered(db.snapshots, +from, +to))
            helper.request("window", {
                from: +from,
                to: +to
            }, null);
    }

    // `text` (optional) replaces the toast; false skips it.
    function rsvp(eventId, response, comment, accountId, cb, text) {
        writes.rsvp(eventId, response, comment, accountId, cb, text);
    }
    function create(draft, cb) {
        writes.create(draft, cb);
    }
    function update(eventId, draft, scope, cb) {
        writes.update(eventId, draft, scope, cb);
    }
    function move(eventId, calendarId, cb) {
        writes.move(eventId, calendarId, cb);
    }
    function remove(eventId, scope, notify, cb) {
        writes.remove(eventId, scope, notify, cb);
    }
    function undo(token, cb) {
        writes.undo(token, cb);
    }

    function join(eventId) {
        if (links.join(eventId))
            joined(eventId);
    }
    function copyLink(eventId) {
        links.copyLink(eventId);
    }
    function openMaps(eventId) {
        links.openMaps(eventId);
    }
    function openInBrowser(eventId) {
        links.openInBrowser(eventId);
    }
    function refresh() {
        refresher.run();
    }

    function openPanel(accountId) {
        accountsCtl.openPanel(accountId);
    }
    function scan(cb) {
        accountsCtl.scan(cb);
    }
    function setConnected(accountId, on) {
        accountsCtl.setConnected(accountId, on);
    }
    function setDefault(accountId) {
        accountsCtl.setDefault(accountId);
    }
    function setHidden(accountId, hidden) {
        accountsCtl.setHidden(accountId, hidden);
    }
    function setCalendarVisible(calendarId, visible) {
        accountsCtl.setCalendarVisible(calendarId, visible);
    }
    function setCalendarColor(calendarId, color) {
        accountsCtl.setCalendarColor(calendarId, color);
    }
    function setLabel(accountId, label, glyphName) {
        accountsCtl.setLabel(accountId, label, glyphName);
    }
    function setIcs(accountId, url, cb) {
        accountsCtl.setIcs(accountId, url, cb);
    }
    function clearIcs(accountId) {
        accountsCtl.clearIcs(accountId);
    }

    // Dev only (fake helper): a raw request, cb(ok, result | { error }); see store/CalendarDev.qml.
    function devRequest(cmd, args, cb) {
        return dev.request(cmd, args, cb);
    }
    function devReset(delayMs) {
        dev.restart(delayMs);
    }

    onStatusChanged: dev.flush()

    onPollSecondsChanged: helper.request("poll", {
        seconds: pollSeconds
    }, null)

    CalendarHelper {
        id: helper

        model: db
        devHooks: dev
        pollSeconds: root.pollSeconds
        onHandshake: {
            feed.send();
            accountsCtl.start();
        }
    }

    CalendarModel {
        id: db

        prefs: IslaState.calendarPrefs
        onInvited: e => root.inviteArrived(e)
        onSynced: refresher.synced()
    }

    CalendarWrites {
        id: writes

        store: root
        core: helper
        model: db
    }

    CalendarFeed {
        id: feed

        core: helper
        model: db
    }

    CalendarAccounts {
        id: accountsCtl

        store: root
        core: helper
        model: db
    }

    CalendarLinks {
        id: links

        store: root
    }

    CalendarRefresh {
        id: refresher

        core: helper
    }

    CalendarDev {
        id: dev

        store: root
        core: helper
        model: db
        onReset: {
            accountsCtl.reset();
            root.resetting();
        }
    }
}
