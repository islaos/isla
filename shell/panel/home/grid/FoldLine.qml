// Where the panel starts scrolling once edit mode is left: a dashed line with its note.
import QtQuick
import qs.glances.parts
import qs.services.state

Item {
    width: parent ? parent.width : 0
    height: 2

    Row {
        x: -4
        spacing: 4

        Repeater {
            model: 40

            delegate: Rectangle {
                width: 6
                height: 2
                color: Theme.inkFaint
            }
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: note.implicitWidth + 16
        height: note.implicitHeight + 2
        radius: 8
        color: Theme.sheet

        Label {
            id: note

            anchors.centerIn: parent
            size: 11
            color: Theme.inkDim
            text: qsTrId("panel.foldLine.scrollsBelowHere")
        }
    }
}
