// The fast-scroll bar's index bubble: a letter, a month or a position, beside the thumb while it is dragged.
import QtQuick
import qs.services.state

// 40 tall, radius 20, `tip` with `tipInk`: a 40 x 40 disc for one
// character at fs(20) bold, else a pill (padding 0 16) at fs(14) bold.
// Digits are tabular, so a position keeps its width while it counts.
Rectangle {
    id: bubble

    property string text: ""
    property bool shown: false
    readonly property bool single: text.length === 1

    width: single ? 40 : Math.max(40, Math.ceil(label.implicitWidth) + 32)
    height: 40
    radius: 20
    color: Theme.tip
    opacity: shown && text !== "" ? 1 : 0
    visible: opacity > 0.001
    transformOrigin: Item.Right
    scale: shown || Theme.reducedMotion ? 1 : 0.92

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 140
            easing.type: Easing.OutCubic
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: bubble.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(bubble.single ? 20 : 14)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.tipInk
        renderType: Theme.textRendering
    }
}
