// The deck's temporary glances: notifications, the track peek, a ringing call and a finished timer.
import QtQuick

// SPEC 2.4: temporary entries { key, id, kind: "temp", data, after } join
// the carousel right after the glance on screen when they arrived, and
// leave by time (notification 5 s, peek 3 s) or by hand. Slice E fills
// the dwell, keep and dismiss motions.
QtObject {
    required property var deck

    property var list: []

    // Inserts `entry` after the current glance and pages to it.
    function arrive(entry) {}

    // Removes the temp `key` (flick up, Super+Alt+Up).
    function dismiss(key) {}

    // Paged away: a notification goes to Pendentes.
    function keep(key) {}
}
