pragma Singleton

// Where an app's icon takes off from: the hub tile or the launcher row that opened it, read by the island's flier (pill/flight).
import QtQuick
import Quickshell
import qs.services.state

// A launch from the hub or the launcher marks the app and the spot of its icon (`from`, in the island's
// pixels around the screen's centre line); the flier flies it to the app's header and back. A launch
// from anywhere else (a notification, a key, IPC) is never marked, so its icon fades in place. A mark
// that no app opening claims within 800 ms lapses, so a later opening never flies a stale icon.
Singleton {
    id: root

    property var app: null
    property string from: "direct"
    property string screen: ""
    property real x: 0
    property real y: 0
    property real size: 32
    // Marked and waiting for the app's view to open.
    property bool armed: false

    // `item`: the tile or row the app leaves from; `at` ({x, y, size} in it) is where its icon sits
    // when that is not the item itself.
    function mark(app, from, item, screen, at) {
        const win = item ? item.Window.window : null;
        if (!win)
            return;
        const spot = at ?? {
            x: 0,
            y: 0,
            size: item.width
        };
        const pos = item.mapToItem(null, spot.x, spot.y);
        root.app = app;
        root.from = from;
        root.screen = screen;
        root.x = (pos.x - win.width / 2) / Theme.ui;
        root.y = pos.y / Theme.ui;
        root.size = spot.size;
        armed = true;
        lapse.restart();
    }

    function clear() {
        armed = false;
        app = null;
    }

    Timer {
        id: lapse

        interval: 800
        onTriggered: if (root.armed)
            root.clear()
    }
}
