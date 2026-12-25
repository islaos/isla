// The monitor's workspace number in a 16 px dim disc, leading the minimal pill.
import QtQuick
import qs.services.state

Rectangle {
    id: pip

    property var workspace: null

    anchors.verticalCenter: parent.verticalCenter
    width: 16
    height: 16
    radius: 8
    color: Theme.fillHover

    Text {
        anchors.centerIn: parent
        text: pip.workspace ? pip.workspace.id : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
