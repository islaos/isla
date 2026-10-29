// One key cap (18 px, radius 5) for the mail app's hints and buttons.
import QtQuick
import qs.services.state

Rectangle {
    id: cap

    property string key
    property color textColor: Theme.inkDim

    implicitWidth: Math.max(18, label.implicitWidth + 10)
    implicitHeight: 18
    radius: 5
    color: Theme.fillHover

    Text {
        id: label

        anchors.centerIn: parent
        text: cap.key
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pointSize: Theme.pt(10.5)
        font.weight: Font.Bold
        color: cap.textColor
        renderType: Theme.textRendering
    }
}
