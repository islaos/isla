pragma Singleton

// Device profiles (profiles.json): the values of every answered control, saved under a name and applied in one go, and which one is still on.
import QtQuick
import Quickshell
import "rules.js" as Rules

Singleton {
    id: root

    readonly property var list: store.data.profiles
    readonly property bool settled: store.settled
    // The one last applied or saved, until a value of it changes.
    property string applied: ""
    readonly property bool holds: {
        const profile = applied !== "" ? find(applied) : null;
        return !profile || Rules.matches(profile.values, Devices.known);
    }

    // Later: clearing `applied` changes what `holds` reads.
    onHoldsChanged: if (!holds)
        Qt.callLater(drop)

    function drop() {
        if (!holds)
            applied = "";
    }

    function find(id) {
        return list.find(p => p.id === id) ?? null;
    }

    function capture() {
        return Rules.capture(Devices.known);
    }

    function save(name, then) {
        Devices.read(() => {
            const id = Date.now().toString(36);
            store.save({
                profiles: list.concat([
                    {
                        id: id,
                        name: name,
                        values: capture()
                    }
                ])
            });
            applied = id;
            then?.();
        });
    }

    // A device that is not there keeps what the profile had for it.
    function saveOver(id, then) {
        Devices.read(() => {
            const next = list.map(p => p.id !== id ? p : Object.assign({}, p, {
                    values: Object.assign({}, p.values, capture())
                }));
            store.save({
                profiles: next
            });
            applied = id;
            then?.();
        });
    }

    // Returns the undo.
    function remove(id) {
        const before = list;
        store.save({
            profiles: before.filter(p => p.id !== id)
        });
        if (applied === id)
            applied = "";
        return () => store.save({
                profiles: before
            });
    }

    // `then(skipped)`: what was absent or held by the device itself.
    function apply(id, then) {
        Devices.read(() => {
            const profile = find(id);
            if (!profile)
                return;
            const plan = Rules.plan(profile.values, Devices.targets);
            applied = "";
            Devices.write(plan.writes);
            applied = id;
            then?.(plan.skipped);
        });
    }

    StateFile {
        id: store

        name: "profiles.json" // i18n: not text
        empty: ({
                profiles: []
            })
    }
}
