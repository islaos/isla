// One of the three count boxes of MirrorSheet: a big number over its label.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: box

    property string number
    property string text
    property bool danger: false

    width: parent ? (parent.width - 20) / 3 : 0
    height: 58
    radius: 12
    color: Theme.fill

    Column {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            text: box.number
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: box.danger ? Theme.danger : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            text: box.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
