// The quick actions card under the pill or a bubble: a black list of a glance's actions, joined by a concave neck.
import QtQuick

// Stub owned by the input slice (gestures SPEC 4.4). `maskItems` lists
// the Items the window's input mask must cover while the card is out.
Item {
    required property var deck
    required property Item shape

    readonly property var maskItems: []
}
