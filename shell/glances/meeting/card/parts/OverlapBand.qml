pragma ComponentBehavior: Bound

// The hatched band over the overlap of two meetings: 135 degree danger stripes inside an outline.
import QtQuick
import qs.services.state

Item {
    id: band

    property var a: null
    property var b: null
    property var timeline: null
    readonly property real os: a && b ? Math.max(a.start, b.start) : 0
    readonly property real oe: a && b ? Math.min(a.end, b.end) : 0

    x: timeline.px(os)
    y: -3
    width: Math.max(0, timeline.px(oe) - x)
    height: 42

    // 135 deg stripes, 3 px every 7 px (7 * sqrt 2 along x). Rotated
    // rectangles, not a Canvas: a Canvas here stalls the island's render.
    Item {
        id: hatch

        anchors.fill: parent
        anchors.margins: 1
        clip: true

        Repeater {
            model: Math.min(80, Math.ceil((hatch.width + 2 * hatch.height) / (7 * Math.SQRT2)) + 1)

            delegate: Rectangle {
                required property int index

                x: -hatch.height + index * 7 * Math.SQRT2
                y: (hatch.height - height) / 2
                width: 3 * Math.SQRT2
                height: hatch.height * 1.5
                rotation: 45
                antialiasing: true
                color: Qt.alpha(Theme.danger, 0.2)
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Theme.danger, 0.45)
    }
}
