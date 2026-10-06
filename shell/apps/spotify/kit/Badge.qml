// A small label chip (the lyrics source, a queue count): 22 tall, fill or accent tint.
import QtQuick
import qs.services.state

Rectangle {
    id: badge

    property string text
    property bool accent: false

    implicitWidth: label.implicitWidth + 18
    implicitHeight: 22
    radius: height / 2
    color: accent ? Theme.accentTint : Theme.fill

    Text {
        id: label

        anchors.centerIn: parent
        text: badge.text
        font.family: Theme.font
        font.pixelSize: 11.5
        color: badge.accent ? Theme.accent : Theme.inkDim
        renderType: Text.NativeRendering
    }
}
