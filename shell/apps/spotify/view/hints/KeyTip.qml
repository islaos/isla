// A key hint bubble hung on a control while Alt is held: small, inverse (tip), bold, under, beside or over it.
import QtQuick
import QtQuick.Effects
import qs.services.state

// Put it inside the control. `side`: "below" (2 px under it), "tucked"
// (2 px into its bottom edge: the transport row, inside the island's
// padding), "right" (4 px right, centered) or "above" (2 px over it).
// Fades 120 ms with `shown`.
Item {
    id: tip

    property string text
    property bool shown: false
    property string side: "below"

    x: side === "right" ? parent.width + 4 : Math.round((parent.width - width) / 2)
    y: side === "right" ? Math.round((parent.height - height) / 2) : side === "above" ? -height - 2 : side === "tucked" ? parent.height - 2 : parent.height + 2
    width: label.implicitWidth + 10
    height: 16
    z: 40
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 5
        blur: 6
        offset.y: 2
        color: Theme.shadow
    }

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: Theme.tip

        Text {
            id: label

            anchors.centerIn: parent
            text: tip.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(10)
            font.weight: Font.Bold
            color: Theme.tipInk
            renderType: Theme.textRendering
        }
    }
}
