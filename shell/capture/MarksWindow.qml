pragma ComponentBehavior: Bound

// A recorded region's corners: a click-through layer over the monitor with four corners just outside the region, in danger, so what is recorded shows and the marks are never in the video.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.state

// Transparent everywhere but the corners, with no input (an empty mask):
// each corner is a 16 px L, 3 px thick, in the 8 px ring around the
// region. It draws once and then nothing: no motion.
PanelWindow {
    id: win

    // [width, height, x, y] in layout coordinates; null a turn before
    // the loader lets go, which keeps the last area.
    required property var region
    readonly property rect area: region ? Qt.rect(region[2] - (screen?.x ?? 0) - 8, region[3] - (screen?.y ?? 0) - 8, region[0] + 16, region[1] + 16) : area

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}

    WlrLayershell.namespace: "isla-capture-marks"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Repeater {
        model: 4

        Item {
            id: corner

            required property int index
            readonly property bool atRight: index % 2 === 1
            readonly property bool atBottom: index >= 2

            x: atRight ? win.area.x + win.area.width - 16 : win.area.x
            y: atBottom ? win.area.y + win.area.height - 16 : win.area.y
            width: 16
            height: 16

            Rectangle {
                y: corner.atBottom ? 13 : 0
                width: 16
                height: 3
                color: Theme.danger
            }
            Rectangle {
                x: corner.atRight ? 13 : 0
                width: 3
                height: 16
                color: Theme.danger
            }
        }
    }
}
