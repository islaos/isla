pragma Singleton
pragma ComponentBehavior: Bound

// First Wi-Fi attempts whose Network page went away mid-join: each is watched until it ends, and forgotten unless it connected, so a wrong key is never kept.
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Networking

// One entry per network name, each with its own watcher. An entry waits
// for its attempt to be seen joining (NetworkManager may still be idle
// right after the call), then forgets the profile once it ends without
// connecting; a connection keeps it. An attempt that never moves gives up
// after 45 s, forgetting unless connected. adopt() hands a network back to
// a page pressing it again: its saved key is the unverified one, so the
// page asks for the password instead of reusing it.
Singleton {
    id: root

    // The orphaned networks, one per name, and the names already seen joining.
    property var entries: []
    property var seenNames: []

    // `seen`: the page already saw the attempt join, so an idle state ends it.
    function add(net, seen) {
        if (entries.some(n => n.name === net.name))
            return;
        if (seen)
            seenNames = seenNames.concat([net.name]);
        entries = entries.concat([net]);
    }

    // True when `net` was an orphan: its entry goes, nothing is forgotten.
    function adopt(net) {
        const had = entries.some(n => n.name === net.name);
        if (had)
            drop(net.name);
        return had;
    }

    // Matched by name: the Instantiator's model data is not the entry itself.
    function finish(net, forget) {
        if (!entries.some(n => n.name === net.name))
            return;
        drop(net.name);
        if (forget && !net.connected && net.known)
            net.forget();
    }

    function drop(name) {
        entries = entries.filter(n => n.name !== name);
        seenNames = seenNames.filter(n => n !== name);
    }

    // A ScriptModel: adding or removing one entry keeps the other watchers.
    Instantiator {
        model: ScriptModel {
            values: root.entries
        }

        delegate: QtObject {
            id: watch

            required property var modelData
            // The attempt was seen joining; only then may an idle state end it.
            property bool seen: root.seenNames.includes(modelData.name)

            function check() {
                const net = modelData;
                if (net.connected)
                    root.finish(net, false);
                else if (net.stateChanging || net.state === ConnectionState.Connecting)
                    seen = true;
                else if (seen)
                    root.finish(net, true);
            }

            readonly property Connections states: Connections {
                target: watch.modelData

                function onStateChanged() {
                    Qt.callLater(watch.check);
                }
            }
            readonly property Timer limit: Timer {
                interval: 45000
                running: true
                // A join still under way (DHCP has 45 s too) gets more time.
                onTriggered: {
                    if (watch.modelData.stateChanging)
                        restart();
                    else
                        root.finish(watch.modelData, true);
                }
            }

            Component.onCompleted: check()
        }
    }
}
