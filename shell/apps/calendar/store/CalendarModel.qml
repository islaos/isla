// The helper's data as it arrives (accounts, calendars, per-account snapshots, the derived view, offline) and the island's shapes built from it.
import QtQuick
import qs.services.demo
import qs.services.state
import "lib/shape.js" as Shape
import "lib/shape-event.js" as ShapeEvent
import "lib/disguise.js" as Disguise
import "lib/queries.js" as Queries
import "model/messages.js" as Messages
import "model/rebuild.js" as Rebuild

// Fed by `handle(message)` with the helper's events (PROTOCOL.md) and by
// the replies the store routes here. `prefs` are Isla's choices
// (IslaState.calendarPrefs). Every change rebuilds `accounts`,
// `calendars` and `events` once (Qt.callLater) and bumps `revision`;
// the events' order, overlaps, today, tomorrow and the live meeting come
// from the helper (`derived`), told what to show through `shown`.
// In demo mode the three carry invented names, addresses and text
// (disguise.js); the raw data stays real.
QtObject {
    id: model

    required property var prefs

    property bool helperReady: false
    property bool fake: false
    property bool accountsKnown: false
    // The helper answered `setAccounts`: it sent every cached snapshot
    // before that reply, so they are in.
    property bool accountsSet: false
    property var rawAccounts: []
    // Account id to its calendars, and to its last snapshot
    // { from, to, events }.
    property var rawCalendars: ({})
    property var snapshots: ({})
    property bool offline: false
    property real offlineSince: 0
    property var waiting: []

    property var accounts: []
    property var calendars: []
    property var events: []
    property int revision: 0
    // Demo mode's real to invented addresses (Disguise.mask), else null.
    property var mask: null
    // The accounts and calendars shown, for the helper's `view` request.
    property var shown: []
    readonly property CalendarDerived derived: CalendarDerived {}

    // A new invite (shaped), not on an account's first sync.
    signal invited(var event)
    signal synced(string accountId)

    readonly property var connected: accounts.filter(a => a.connected)
    // Connected accounts that sync and so owe a first snapshot.
    readonly property var syncing: connected.filter(a => a.state === "ok" || a.state === "ics")
    readonly property bool firstSync: syncing.some(a => !snapshots[a.id])
    // Set with `shown` on each rebuild: everything shown is here (the
    // accounts, the calendars, the first snapshot of each that syncs). The
    // helper runs the live meeting only then, so a call in progress never
    // looks over on partial data.
    property bool complete: false

    readonly property string status: {
        // Fake mode connects every account on a first run (CalendarAccounts):
        // no signedOut blip before that.
        if (!helperReady || !accountsKnown || (fake && !prefs.setUp))
            return "loading"; // i18n: not text
        if (connected.length === 0)
            return "signedOut";
        if (offline)
            return "offline"; // i18n: not text
        return firstSync ? "loading" : "ok"; // i18n: not text
    }

    // The first account problem, else offline with the time of the data.
    readonly property var notice: Messages.notice(connected, offline, offlineSince)

    onPrefsChanged: changed()
    readonly property bool demo: Demo.active
    onDemoChanged: changed()
    // Calendar colours are made legible for the active theme: a theme
    // change re-derives them once its crossfade has settled. A language change
    // does too: account names and untitled events are words.
    readonly property string themeKey: String(Theme.sheet) + String(Theme.ink) + qsTr("en", "locale code for day and month names")
    onThemeKeyChanged: themeSettled.restart()
    readonly property Timer themeSettled: Timer {
        interval: 400
        onTriggered: model.changed()
    }

    function changed() {
        Qt.callLater(rebuild);
    }

    // Back to nothing known (the helper restarts).
    function clear() {
        helperReady = false;
        accountsKnown = false;
        accountsSet = false;
        rawAccounts = [];
        rawCalendars = {};
        snapshots = {};
        offline = false;
        offlineSince = 0;
        waiting = [];
        derived.clear();
        changed();
    }

    function setAccounts(list) {
        rawAccounts = list || [];
        accountsKnown = true;
        changed();
    }

    function setCalendars(accountId, list) {
        rawCalendars = Object.assign({}, rawCalendars, {
            [accountId]: list || []
        });
        changed();
    }

    function handle(m) {
        return Messages.handle(model, m);
    }

    // An invite whose calendar is not known yet (right after a start)
    // waits for the next rebuild.
    function announce(raw) {
        const e = shapeOne(raw);
        if (e)
            invited(e);
        else
            waiting.push(raw);
    }

    // One raw event in the island's shape (no overlaps), or null when its
    // calendar or account is unknown. In demo mode with the title the
    // list shows (Disguise.spread).
    function shapeOne(raw) {
        return Rebuild.shapeOne(model, raw);
    }

    function shape(raw, cal, acc) {
        const e = ShapeEvent.event(raw, cal, acc);
        return mask ? Disguise.event(e, mask) : e;
    }

    // Replaces (or adds) one raw event in its account's snapshot: a write
    // shows at once, before the sync that follows it.
    function patch(raw) {
        drop(raw.id, raw.account);
        const snap = snapshots[raw.account];
        if (snap)
            snap.events.push(raw);
        changed();
    }

    function drop(id, accountId) {
        const snap = snapshots[accountId];
        if (snap)
            snap.events = snap.events.filter(e => e.id !== id);
        changed();
    }

    function rebuild() {
        Rebuild.run(model, hue => Theme.legibleTint(hue, 3));
    }

    // People to invite from one account's events (guests autocomplete);
    // invented ones in demo mode.
    function guests(accountId) {
        const snap = snapshots[accountId];
        return demo ? Disguise.guests() : Queries.guests(snap ? snap.events : []);
    }
}
