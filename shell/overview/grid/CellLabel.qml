// A workspace cell's label under its box: its name and the attention dot.
import QtQuick
import qs.services.state

Row {
    id: label

    property string name: ""
    property bool attention: false

    spacing: 8

    Text {
        text: label.name !== "" ? qsTrId("overview.cellLabel.workspace").arg(label.name) : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        radius: 3
        color: Theme.attention
        visible: label.attention
    }
}
