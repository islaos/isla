pragma Singleton

// Tailscale through isla-system's LocalAPI client: whether tailscaled runs here, its state, peers and exit node while a view watches, and turning it on or off or picking the exit node.
import QtQuick
import Quickshell
import qs.services.core

// Views hold the watch through a TailscaleWatch while they are on screen;
// the first hold sends `tailscaleWatch` (the helper then follows tailscaled's
// IPN bus, event driven, nothing polls) and `tailscaleUnwatch` goes 1 s after
// the last release, so a card closing into the pill row never reconnects
// (packages/isla-system/PROTOCOL.md, "Tailscale"). `present` comes from a
// stat of tailscaled's socket at start and on resume, so the glance costs
// nothing while nothing shows it.
TailscaleState {
    id: root

    // owner -> true; whether `tailscaleWatch` was sent.
    property var holders: ({})
    property bool watching: false
    property int nextOwner: 1

    function owner() {
        return "t" + nextOwner++;
    }

    function hold(id) {
        holders = Object.assign({}, holders, {
            [id]: true
        });
        linger.stop();
        watch();
    }

    // Sends the watch once something holds it and tailscaled is there.
    function watch() {
        if (watching || !present || Object.keys(holders).length === 0)
            return;
        watching = true;
        IslaSystem.request("tailscaleWatch", {}, (ok, code) => {
            if (!ok)
                root.lost();
        });
    }

    function release(id) {
        if (!(id in holders))
            return;
        const next = Object.assign({}, holders);
        delete next[id];
        holders = next;
        if (Object.keys(next).length === 0 && watching)
            linger.restart();
    }

    function unwatch() {
        if (Object.keys(holders).length > 0 || !watching)
            return;
        watching = false;
        IslaSystem.request("tailscaleUnwatch", {}, null);
    }

    function probe() {
        IslaSystem.request("tailscaleProbe", {}, (ok, result) => {
            if (!ok) {
                if (result === "unknown")
                    console.warn("isla-system has no Tailscale client"); // i18n: not text
                root.present = false;
                return;
            }
            root.present = result.present === true;
            root.watch();
        });
    }

    // The socket is gone (the watch answered offline): the glance hides
    // until a probe finds it again. A tailscaled restart under a watch is
    // only `unavailable` for a moment: the helper reconnects by itself.
    function lost() {
        watching = false;
        present = false;
        state = "unknown";
    }

    Component.onCompleted: probe()

    Timer {
        id: linger

        interval: 1000
        onTriggered: root.unwatch()
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "tailscale")
                root.take(m);
        }

        function onResumed() {
            root.probe();
        }

        // A restarted helper watches nothing: probe and watch again.
        function onStopped() {
            root.watching = false;
            root.state = "unknown";
            Qt.callLater(root.probe);
        }
    }
}
