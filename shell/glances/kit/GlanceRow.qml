// Base of every glance row in the pill: the deck, the entry, and the pill radius it asks for.
import QtQuick

// A glance's one line in the pill, centred by the pager. Rows set their
// intrinsic implicitWidth (nowrap) and one of the shell's heights: 32
// (radius 16), 40 (20), 56 (26) or 64 (32). The pager blends the size and
// radius of two neighbours while it moves.
Item {
    // The island's Deck (shell/pill/deck) and this row's carousel entry
    // ({ key, id, kind, data }).
    property var deck: null
    property var entry: null
    property string screenName
    property real radius: implicitHeight / 2
    // On screen and still: the current glance while the pager rests.
    property bool settled: false

    implicitHeight: 32
}
