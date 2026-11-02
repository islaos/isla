// The helper's data as it arrives (accounts, calendars, per-account snapshots, the derived view, offline) and the island's shapes built from it.
import QtQuick
import qs.services.demo
import qs.services.state
import "shape.js" as Shape
import "disguise.js" as Disguise
import "queries.js" as Queries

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
            return "loading";
        if (connected.length === 0)
            return "signedOut";
        if (offline)
            return "offline";
        return firstSync ? "loading" : "ok";
    }

    // The first account problem, else offline with the time of the data.
    readonly property var notice: {
        for (const a of connected)
            if (a.state === "reauth" || a.state === "blocked" || a.state === "ics")
                return {
                    kind: a.state,
                    account: a.label,
                    accountId: a.id,
                    at: a.syncedAt
                };
        return offline ? {
            kind: "offline",
            account: "",
            accountId: "",
            at: offlineSince > 0 ? new Date(offlineSince) : null
        } : null;
    }

    onPrefsChanged: changed()
    readonly property bool demo: Demo.active
    onDemoChanged: changed()
    // Calendar colours are made legible for the active theme: a theme
    // change re-derives them once its crossfade has settled.
    readonly property string themeKey: String(Theme.sheet) + String(Theme.ink)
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
        switch (m.event) {
        case "accountsChanged":
            return setAccounts(m.accounts);
        case "calendars":
            return setCalendars(m.account, m.calendars);
        case "snapshot":
            // The `view` it changes comes next and rebuilds.
            snapshots = Object.assign({}, snapshots, {
                [m.account]: {
                    from: m.from,
                    to: m.to,
                    events: m.events || []
                }
            });
            return;
        case "synced":
            rawAccounts = rawAccounts.map(a => a.id === m.account ? Object.assign({}, a, {
                        syncedAt: m.at
                    }) : a);
            synced(m.account);
            return changed();
        case "offline":
            offline = true;
            offlineSince = m.since || 0;
            return;
        case "online":
            offline = false;
            return;
        case "invite":
            return Qt.callLater(() => model.announce(m.invite));
        default:
            if (derived.handle(m))
                changed();
        }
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
        const cal = calendars.find(c => c.id === raw.calendar && c.accountId === raw.account);
        const acc = accounts.find(a => a.id === raw.account);
        const e = cal && acc ? shape(raw, cal, acc) : null;
        const shown = mask && e ? events.find(x => x.id === e.id) : null;
        if (shown)
            e.title = shown.title;
        return e;
    }

    function shape(raw, cal, acc) {
        const e = Shape.event(raw, cal, acc);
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

    // `complete`: the accounts known, and each connected one that syncs,
    // or has a disk cache the helper sends on start whatever its state
    // (`syncedAt`), with its snapshot and, when shown, its calendars.
    function isComplete(accs) {
        if (!helperReady || !accountsKnown || !accountsSet || (fake && !prefs.setUp))
            return false;
        const owing = accs.filter(a => a.connected && (a.state === "ok" || a.state === "ics" || a.syncedAt));
        return owing.every(a => snapshots[a.id] && (a.hidden || rawCalendars[a.id] !== undefined));
    }

    function rebuild() {
        const p = {
            connected: prefs.accounts || [],
            hidden: prefs.hidden || [],
            defaultId: prefs.defaultId || "",
            labels: prefs.labels || {},
            colors: prefs.colors || {},
            shown: prefs.shown || {}
        };
        const real = Shape.accounts(rawAccounts, p);
        const accs = demo ? Disguise.accounts(real) : real;
        const cals = [];
        for (const a of accs)
            for (const c of rawCalendars[a.id] || []) {
                const cal = Shape.calendar(c, a, p, hue => Theme.legibleTint(hue, 3));
                cals.push(demo ? Disguise.calendar(cal, a) : cal);
            }
        mask = demo ? Disguise.mask(real, accs) : null;
        accounts = accs;
        calendars = cals;
        shown = derived.shown(accs, cals);
        complete = isComplete(accs);
        events = derived.build(accs, cals, snapshots, shape, mask ? Disguise.spread : null);
        revision++;
        const held = waiting;
        waiting = [];
        for (const raw of held)
            announce(raw);
    }

    // People to invite from one account's events (guests autocomplete);
    // invented ones in demo mode.
    function guests(accountId) {
        const snap = snapshots[accountId];
        return demo ? Disguise.guests() : Queries.guests(snap ? snap.events : []);
    }
}
