// One key in the viewer's tooltip and keyboard help: 20 tall, radius 6, the tip's ink at 16% under it, 11 bold.
import QtQuick
import qs.services.state

Rectangle {
    id: cap

    property string key
    property color ink: Theme.tipInk

    implicitWidth: Math.max(20, label.implicitWidth + 16)
    implicitHeight: 20
    radius: 6
    color: Qt.alpha(cap.ink, 0.16)

    Text {
        id: label

        anchors.centerIn: parent
        text: cap.key
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        color: cap.ink
        renderType: Theme.textRendering
    }
}
