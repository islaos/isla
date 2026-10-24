// A key combination shown as a keycap ("Super+Shift+O"): 11 px bold dim on the fill, radius 8.
import QtQuick
import qs.services.state

// HANDOFF "Keycap": padding 4 8, radius 8, `fill`, `inkDim`, fs(11) bold.
Rectangle {
    id: cap

    property string keys

    implicitWidth: label.implicitWidth + 16
    implicitHeight: label.implicitHeight + 8
    radius: 8
    color: Theme.fill

    Text {
        id: label

        anchors.centerIn: parent
        text: cap.keys
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
