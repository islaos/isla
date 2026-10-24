pragma Singleton

// The Bluetooth page's scan: a discovery of its own for 30 s at most, kept while its Control center stays on the page (under the pairing card too), stopped when it closes, leaves the page or the adapter goes off.
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// start(view) begins (or extends) a scan for that ControlView. The page
// on screen may be destroyed while the scan runs (the pairing card covers
// it), so the scan follows the view instead: it ends when the view stops
// wanting the screen or leaves the Bluetooth page, after 30 s, or when the
// adapter powers off. A discovery somebody else started is left running.
Singleton {
    id: root

    property var view: null
    property bool scanning: false
    property bool ownScan: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled
    readonly property bool held: view !== null && view.wanted && view.page === "bluetooth" && on

    function start(by) {
        if (!on)
            return;
        view = by;
        scanning = true;
        limit.restart();
        if (!adapter.discovering) {
            adapter.discovering = true;
            ownScan = true;
        }
    }

    function stop() {
        scanning = false;
        limit.stop();
        if (ownScan && on)
            adapter.discovering = false;
        ownScan = false;
        view = null;
    }

    // Later: stop() clears `view`, which `held` reads.
    onHeldChanged: if (!held && scanning)
        Qt.callLater(() => {
            if (!root.held && root.scanning)
                root.stop();
        })

    Timer {
        id: limit

        interval: 30000
        onTriggered: root.stop()
    }
}
