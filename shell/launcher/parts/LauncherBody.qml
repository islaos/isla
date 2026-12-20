// What every launcher mode's body offers the launcher: its query, the height it needs, and the keys routed to it.
import QtQuick

// A body below the field (AppsBody, CalcBody, EmojiBody, ClipBody). The
// launcher sizes the island from `contentHeight` (0 shows the bare
// field) and calls move(delta) for the arrows and Tab (delta 1 or -1, 8
// or -8 in a grid), activate(shift) for Enter and remove() for Delete. A
// body without a list or without deletions keeps the defaults.
Item {
    property string query
    property real contentHeight: 0

    // A row's right click: its menu `list` (ContextMenu items) wanted at
    // (`x`, `y`) in `row`; the launcher draws it.
    signal menuRequested(var list, Item row, real x, real y)

    function move(delta) {
    }

    function activate(shift) {
    }

    function remove() {
    }
}
