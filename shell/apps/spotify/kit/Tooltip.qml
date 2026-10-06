// A tooltip drawn inside the island (times over the scrubber, the volume percent, a disabled control's reason).
import QtQuick
import QtQuick.Effects
import qs.services.state

// Place it with x/y like any item: `anchorX` is the point it centers on
// (in the parent's coordinates) and `y` its top. Fades in and out with
// `shown`. Text is tabular, so a ticking time never jitters.
Item {
    id: tip

    property string text
    property bool shown: false
    property real anchorX: 0

    x: Math.round(anchorX - width / 2)
    width: label.implicitWidth + 16
    height: 22
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    z: 30

    Behavior on opacity {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 8
        blur: 16
        offset.y: 6
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.tip

        Text {
            id: label

            anchors.centerIn: parent
            text: tip.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
