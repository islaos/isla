pragma Singleton

// The calendar's data service: runs isla-calendar, keeps accounts, calendars and the merged events, answers queries and writes.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.island
import qs.services.system
import qs.services.state
import qs.apps.calendar.store
import "store/queries.js" as Queries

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
    readonly property bool active: helper.wanted && !helper.failed
    readonly property bool fake: db.fake
    readonly property string status: db.status
    readonly property var notice: db.notice
    readonly property var offlineSince: db.offline && db.offlineSince > 0 ? new Date(db.offlineSince) : null
    readonly property var syncedAt: {
        const times = db.accounts.filter(a => a.syncedAt).map(a => a.syncedAt.getTime());
        return times.length ? new Date(Math.max(...times)) : null;
    }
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
    readonly property var liveState: db.derived.live
    readonly property var palette: [["#5fb4f0", "Blue"], ["#4fd1c5", "Turquoise"], ["#5ccf8f", "Green"], ["#e8c547", "Yellow"], ["#f6a04d", "Orange"], ["#ef7d7d", "Tomato"], ["#f08ec0", "Pink"], ["#c08ef0", "Lavender"]].map(([color, name]) => ({
                color: color,
                name: name
            }))
    // Any island not at rest (a view, an app, a card open): sync faster.
    readonly property int pollSeconds: Decks.all.some(d => d.busy) ? 120 : 300

    property int devDelay: 0
    property var devHeld: []
    property bool refreshing: false
    property bool refreshPending: false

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

    function eventsOn(date) { return db.derived.on(date); }
    function eventsBetween(from, to) { return db.derived.between(from, to); }
    function find(id) { return events.find(e => e.id === id) ?? null; }
    function byKey(key) { return db.derived.byKey[key] ?? null; }
    function liveOp(op, args) { helper.request("live", Object.assign({ op: op }, args || {}), null); }
    function conflicts(event) { return event ? Queries.conflicts(eventsBetween(event.start, event.end), event) : []; }
    function freeAfter(date) { return Queries.freeAfter(eventsOn(date)); }
    function search(query) { return Queries.search(events, query, Clock.ms()); }
    function guests(accountId) { return db.guests(accountId); }
    function account(id) { return accounts.find(a => a.id === id) ?? null; }
    function calendar(id) { return calendars.find(c => c.id === id) ?? null; }
    // New events go to the default account's primary calendar.
    function defaultCalendar() {
        const acc = connected.find(a => a.isDefault);
        return calendars.find(c => acc && c.accountId === acc.id && c.primary && c.writable) ?? calendars.find(c => c.writable) ?? null;
    }

    // Makes sure [from, to) is synced; the snapshot that follows brings it.
    function widen(from, to) {
        const f = +from, t = +to;
        const snaps = Object.values(db.snapshots);
        if (snaps.length > 0 && snaps.every(s => s.from <= f && s.to >= t))
            return;
        helper.request("window", {
            from: f,
            to: t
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
        if (refreshing)
            return;
        refreshing = true;
        refreshPending = true;
        refreshMinTimer.restart();
        refreshMaxTimer.restart();
        helper.request("refresh", {}, ok => {
            if (!ok) {
                refreshing = false;
                refreshPending = false;
                refreshMinTimer.stop();
                refreshMaxTimer.stop();
            }
        });
    }

    function onAccountSynced() {
        refreshPending = false;
        if (!refreshMinTimer.running)
            refreshing = false;
    }

    Timer {
        id: refreshMinTimer

        interval: 650
        onTriggered: {
            if (!root.refreshPending)
                root.refreshing = false;
        }
    }

    Timer {
        id: refreshMaxTimer

        interval: 10000
        onTriggered: {
            root.refreshPending = false;
            root.refreshing = false;
        }
    }

    function openPanel(accountId) { accountsCtl.openPanel(accountId); }
    function scan(cb) { accountsCtl.scan(cb); }
    function setConnected(accountId, on) { accountsCtl.setConnected(accountId, on); }
    function setDefault(accountId) { accountsCtl.setDefault(accountId); }
    function setHidden(accountId, hidden) { accountsCtl.setHidden(accountId, hidden); }
    function setCalendarVisible(calendarId, visible) { accountsCtl.setCalendarVisible(calendarId, visible); }
    function setCalendarColor(calendarId, color) { accountsCtl.setCalendarColor(calendarId, color); }
    function setLabel(accountId, label, glyphName) { accountsCtl.setLabel(accountId, label, glyphName); }
    function setIcs(accountId, url, cb) { accountsCtl.setIcs(accountId, url, cb); }
    function clearIcs(accountId) { accountsCtl.clearIcs(accountId); }

    // Dev only (fake helper): a raw request, cb(ok, result | { error }).
    // Held while the first sync runs (after a start or devReset), so a
    // scene's fakeInvite or fakeState lands on synced accounts.
    function devRequest(cmd, args, cb) {
        if (!fake)
            return cb && cb(false, {
                error: "notFake"
            });
        if (status === "loading")
            return devHeld.push([cmd, args, cb]);
        helper.request(cmd, args || {}, (ok, r, message) => cb && cb(ok, ok ? r : {
                error: r,
                message: message
            }));
    }

    onStatusChanged: {
        const held = status === "loading" ? [] : devHeld;
        devHeld = status === "loading" ? devHeld : [];
        for (const [cmd, args, cb] of held)
            devRequest(cmd, args, cb);
    }

    // Dev only: a fresh world (helper restarted, settings back to a first
    // run, live state and notices cleared); `delayMs` holds the first
    // sync back that long (the loading skeletons).
    function devReset(delayMs) {
        devDelay = delayMs || 0;
        devHeld = [];
        db.clear();
        accountsCtl.reset();
        resetting();
        helper.restartNow();
    }

    onPollSecondsChanged: helper.request("poll", {
        seconds: pollSeconds
    }, null)

    CoreProcess {
        id: helper

        binary: Quickshell.env("ISLA_CALENDAR_BIN") || "isla-calendar"
        name: "isla-calendar"
        onEvent: m => {
            if (m.event !== "ready")
                return db.handle(m);
            db.fake = !!m.fake;
            db.helperReady = true;
            if (root.devDelay > 0)
                helper.request("fakeDelay", {
                    ms: root.devDelay
                }, null);
            root.devDelay = 0;
            helper.markReady();
            helper.request("poll", {
                seconds: root.pollSeconds
            }, null);
            feed.send();
            accountsCtl.start();
        }
        onStopped: db.clear()
    }

    CalendarModel {
        id: db

        prefs: IslaState.calendarPrefs
        onInvited: e => root.inviteArrived(e)
        onSynced: root.onAccountSynced()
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
}
