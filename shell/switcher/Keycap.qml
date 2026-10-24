// A key cap (HANDOFF "Keycap"): the key's name in bold 11 px on the fill, padding 4 8, radius 8.
import QtQuick
import qs.services.state

Rectangle {
    property alias key: label.text

    implicitWidth: label.implicitWidth + 16
    implicitHeight: label.implicitHeight + 8
    radius: 8
    color: Theme.fill

    Text {
        id: label

        anchors.centerIn: parent
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
