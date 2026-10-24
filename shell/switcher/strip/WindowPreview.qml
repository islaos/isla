// A window's picture in the switcher: one frame of it captured as the overlay comes up, covering 184 x 108 from its top; until then, or with no capture, the raised box with its app icon 48.
import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services.state

// One ScreencopyView per window (Hyprland's toplevel export), not live:
// a single frame when `capturing` turns on, and its buffer goes when it
// turns off, so a closed switcher holds no capture.
ClippingRectangle {
    id: preview

    // The HyprlandToplevel.
    property var toplevel: null
    property string icon: ""
    property bool capturing: false

    readonly property var source: capturing && toplevel && toplevel.wayland ? toplevel.wayland : null

    width: 184
    height: 108
    radius: 14
    color: Theme.raised

    IconImage {
        anchors.centerIn: parent
        implicitSize: 48
        // Rasterized at the interface size, sharp under the overlay's scale.
        backer.sourceSize.width: actualSize * Theme.ui
        backer.sourceSize.height: actualSize * Theme.ui
        source: preview.icon
        visible: preview.icon !== "" && copy.opacity < 1
        asynchronous: true
    }

    ScreencopyView {
        id: copy

        // Covers the box, centred across and from the window's top, where
        // its title and toolbar are.
        readonly property real fit: sourceSize.width > 0 && sourceSize.height > 0 ? Math.max(preview.width / sourceSize.width, preview.height / sourceSize.height) : 0

        x: Math.round((preview.width - width) / 2)
        width: Math.ceil(sourceSize.width * fit)
        height: Math.ceil(sourceSize.height * fit)
        captureSource: preview.source
        live: false
        opacity: hasContent ? 1 : 0

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }
}
