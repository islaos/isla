// The small accent tag after a PickMenu row's label ("New", "Default").
import QtQuick
import qs.services.state

Rectangle {
    property string label

    visible: label !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: tagText.implicitWidth + 10
    height: 16
    radius: 6
    color: Theme.accentTint

    Text {
        id: tagText

        anchors.centerIn: parent
        text: parent.label
        font.family: Theme.font
        font.pointSize: Theme.pt(10.5)
        font.weight: Font.Bold
        color: Theme.accent
        renderType: Theme.textRendering
    }
}
