pragma Singleton

// The plugin host: keeps one PluginInstance per enabled plugin, publishes what they contribute and why one failed.
import QtQuick
import Quickshell
import qs.services.plugins.registry
import "rules.js" as Rules

Singleton {
    id: root

    // { id: PluginInstance }
    property var instances: ({})
    // { id: reason } for what went wrong while running.
    property var faults: ({})
    // { id: reason } while its last search threw; the next good one clears it.
    property var searchFaults: ({})

    readonly property Component instanceComponent: Component {
        PluginInstance {}
    }

    function start() {
        apply(PluginStore.entries);
    }

    // The reason shown for `entry`, "" when all is well.
    function failure(entry) {
        const instance = instances[entry.id];
        return entry.error || instance?.error || instance?.context?.helperFailure || faults[entry.id] || searchFaults[entry.id] || "";
    }

    function apply(entries) {
        const loaded = {};
        for (const id in instances)
            loaded[id] = instances[id].loadedKey;
        const plan = Rules.plan(loaded, entries);
        const next = Object.assign({}, instances);
        const gone = plan.drop.map(id => next[id]);
        for (const id of plan.drop) {
            delete next[id];
            delete faults[id];
            delete searchFaults[id];
        }
        for (const entry of plan.add) {
            next[entry.id] = instanceComponent.createObject(root, {
                entry: entry
            });
            next[entry.id].load();
        }
        for (const entry of plan.keep)
            next[entry.id].update(entry);
        instances = next;
        publish();
        for (const instance of gone) {
            instance.context?.stopHelper();
            // After the views let go of its glances.
            instance.destroy(1000);
        }
    }

    function publish() {
        const all = Object.keys(instances).sort().map(id => instances[id]);
        const gather = name => all.reduce((list, i) => list.concat(i[name]), []);
        // Reassigned only on a change: every island recomposes on the
        // glances, and a page rebuilds its controls or its views.
        for (const kind of ["glances", "controls", "views"]) {
            const found = gather(kind);
            if (!Rules.same(found, PluginRegistry[kind]))
                PluginRegistry[kind] = found;
        }
        PluginRegistry.sources = gather("sources");
        PluginRegistry.commands = gather("commands");
    }

    Connections {
        target: PluginStore

        function onEntriesChanged() {
            root.apply(PluginStore.entries);
        }
    }

    Connections {
        target: PluginRegistry

        function onSearched(plugin, reason) {
            const short = reason.slice(0, 300);
            if ((root.searchFaults[plugin] ?? "") === short)
                return;
            if (short !== "")
                console.warn("plugin " + plugin + " search failed: " + short); // i18n: not text
            // Later: the search runs inside a binding.
            Qt.callLater(() => root.searchFaults = Object.assign({}, root.searchFaults, {
                    [plugin]: short
                }));
        }

        function onFaulted(plugin, reason) {
            console.warn("plugin " + plugin + " failed: " + reason); // i18n: not text
            const next = Object.assign({}, root.faults);
            next[plugin] = reason.slice(0, 300);
            // Later: a fault is raised from inside a binding.
            Qt.callLater(() => root.faults = next);
        }
    }
}
