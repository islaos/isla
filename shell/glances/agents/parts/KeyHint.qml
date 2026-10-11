// A key hint chip: the digit that picks a choice in a prompt card.
import QtQuick
import qs.services.state

// 18 px square, radius 5, the fill (or `onFill` over a filled button),
// the key in 11 px bold tabular figures.
Rectangle {
    id: hint

    property string key
    property color ink: Theme.inkDim
    property bool onFill: false

    width: 18
    height: 18
    radius: 5
    color: onFill ? Qt.alpha(Theme.rest, 0.18) : Theme.fill

    Text {
        anchors.centerIn: parent
        text: hint.key
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
        color: hint.ink
        renderType: Theme.textRendering
    }
}
