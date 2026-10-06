pragma Singleton

// Pendentes: notifications kept for later (paged away, arrived while busy, expired off screen), shared by every monitor.
import QtQuick
import Quickshell

// Stub owned by the notifications slice. `items` holds the
// NotificationCenter notifications kept, newest first; a notification
// closed by its sender leaves by itself.
Singleton {
    property var items: []
    readonly property int count: items.length

    function add(n) {}

    function remove(n) {}

    // Marcar tudo como lido.
    function clear() {}
}
