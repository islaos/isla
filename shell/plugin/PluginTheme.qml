pragma Singleton

// The theme tokens a plugin may use; they follow light, dark and the palette.
import QtQuick
import Quickshell
import qs.services.state

Singleton {
    readonly property color ink: Theme.ink
    readonly property color inkDim: Theme.inkDim
    readonly property color inkFaint: Theme.inkFaint
    readonly property color accent: Theme.accent
    readonly property color danger: Theme.danger
    readonly property color fill: Theme.fill
    readonly property color raised: Theme.raised
    readonly property string font: Theme.font
    // Hold still: no loops, no movement.
    readonly property bool reducedMotion: Theme.reducedMotion

    // A font size under the interface's text size.
    function fontSize(px) {
        return Theme.fs(px);
    }
}
