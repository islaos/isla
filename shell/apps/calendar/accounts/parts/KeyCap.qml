// One key cap (mock .c-kbd): a small rounded face with the key's name.
import QtQuick
import qs.services.state

Rectangle {
    id: cap

    property string text
    property color textColor: Theme.inkDim
    property color face: Theme.fillHover

    implicitWidth: Math.max(18, label.implicitWidth + 10)
    implicitHeight: 18
    radius: 5
    color: face

    Text {
        id: label

        anchors.centerIn: parent
        text: cap.text
        font.family: Theme.font
        font.pointSize: Theme.pt(10.5)
        font.weight: Font.Bold
        color: cap.textColor
        renderType: Theme.textRendering
    }
}
