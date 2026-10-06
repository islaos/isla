// A 22 px numbered step dot (mock .cx-num).
import QtQuick
import qs.services.state

Rectangle {
    property alias text: label.text

    implicitWidth: 22
    implicitHeight: 22
    radius: 11
    color: Theme.fill

    Text {
        id: label

        anchors.centerIn: parent
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
