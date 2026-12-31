// What the running games do to the devices: snapshot before the first, the last started wins, restore when the last closes.
import QtQuick
import qs.services.games
import "game-rules.js" as Rules
import "rules.js" as Writes

// Games are watched only while a rule names a profile or a snapshot waits.
// The state is saved, so a restart mid game still restores; `pending` holds
// what a sleeping or unplugged device is still owed.
QtObject {
    id: session

    required property var rules
    readonly property var state: rules.state
    readonly property bool unresolved: !Games.loaded && (state.fallback !== "" || Object.keys(state.games).length > 0)
    readonly property bool wanted: rules.settled && (state.snapshot !== null || unresolved || Rules.named(state, Games.settings.exceptions, rules.ids))
    readonly property bool ready: wanted && Profiles.settled && Games.loaded && heard
    // Which owed devices are back; empty, and nothing is watched, while none is owed.
    readonly property string back: Object.keys(state.pending).length > 0 ? Devices.present.filter(k => state.pending[k]).join() : ""
    property bool holding: false
    // The watch has answered since it was turned on: an empty list before
    // that says nothing about what runs.
    property bool heard: false

    function next() {
        const last = state.order[state.order.length - 1];
        if (last === undefined)
            return state.snapshot ? "restore" : ""; // i18n: not text
        return Rules.profileFor(state, last, Games.settings.exceptions, rules.ids);
    }

    function evaluate() {
        if (!ready)
            return;
        const order = Rules.order(state.order, Games.running);
        if (order.join() !== state.order.join())
            rules.save({
                order: order
            });
        if (next() !== state.on)
            Devices.read(settle);
    }

    function settle() {
        const id = next();
        if (id === state.on)
            return;
        const profile = Profiles.find(id);
        const snapshot = state.snapshot ?? Object.assign(Profiles.capture(), state.pending);
        rules.save({
            on: profile ? id : "",
            snapshot: id === "restore" ? null : snapshot
        });
        push(profile ? profile.values : snapshot);
        Profiles.applied = profile ? id : "";
    }

    function push(values) {
        const plan = Writes.plan(values, Devices.targets);
        const owed = {};
        for (const s of plan.skipped.filter(s => s.id === ""))
            owed[s.key] = values[s.key];
        rules.save({
            pending: owed
        });
        Devices.write(plan.writes);
    }

    // A device that came back gets what it is owed; mid game, its own
    // values first join the snapshot.
    function flush() {
        const owed = Object.assign({}, state.pending);
        const snapshot = state.snapshot ? Object.assign({}, state.snapshot) : null;
        for (const key in owed) {
            if (!Devices.targets[key])
                continue;
            if (snapshot && !snapshot[key])
                snapshot[key] = Writes.capture(Devices.targets)[key];
            Devices.write(Writes.plan({
                [key]: owed[key]
            }, Devices.targets).writes);
            delete owed[key];
        }
        rules.save({
            pending: owed,
            snapshot: snapshot
        });
    }

    function watch() {
        if (wanted === holding)
            return;
        holding = wanted;
        if (!wanted) {
            heard = false;
            Games.release();
            return;
        }
        Games.hold();
        Games.load();
    }

    onWantedChanged: watch()
    onReadyChanged: Qt.callLater(evaluate)
    onBackChanged: if (back !== "")
        Devices.read(flush)
}
