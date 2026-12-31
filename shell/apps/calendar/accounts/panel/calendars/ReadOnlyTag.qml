// The "read only" tag after a calendar's name in the panel.
import QtQuick
import qs.services.state

Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: tagText.implicitWidth + 14
    height: 18
    radius: 9
    color: Theme.fill

    Text {
        id: tagText

        anchors.centerIn: parent
        text: qsTrId("calendar.readOnlyTag.readOnly")
        font.family: Theme.font
        font.pointSize: Theme.pt(10.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
