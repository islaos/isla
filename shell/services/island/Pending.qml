pragma Singleton

// Pending: notifications kept for later (paged away, arrived while busy, expired off screen), shared by every monitor.
import QtQuick
import Quickshell

// `items` holds NotificationCenter notifications, newest first. One closed
// by its sender (or dismissed from the history) leaves by itself. The
// notifications screen and the Pending glance read it.
Singleton {
    id: root

    property var items: []
    readonly property int count: items.length

    function add(n) {
        if (!n || items.includes(n))
            return;
        items = [n].concat(items);
        if (n.closed)
            n.closed.connect(() => root.remove(n));
    }

    function remove(n) {
        if (items.includes(n))
            items = items.filter(x => x !== n);
    }

    // Mark all as read: the list empties; the history keeps them.
    function clear() {
        items = [];
    }
}
