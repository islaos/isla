// The island's bubbles and ears beside the pill, drawn on one goo layer with their necks.
import QtQuick

// Stub owned by the bubbles slice (gestures SPEC 2.3, 2.5, 4.3).
// `maskItems` lists the Items the window's input mask must cover.
Item {
    required property var deck
    required property Item shape

    readonly property var maskItems: []
}
