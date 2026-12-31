pragma ComponentBehavior: Bound

// The Agenda / Week / Month segmented control (keys 1 2 3).
import QtQuick
import qs.services.state

Rectangle {
    id: modes

    required property var view
    readonly property var options: [["agenda", qsTrId("calendar.modeSwitch.agenda")], ["week", qsTrId("calendar.modeSwitch.week")], ["month", qsTrId("calendar.modeSwitch.month")]]

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 34
    radius: 17
    color: Theme.fill

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: modes.options

            Rectangle {
                id: segment

                required property var modelData
                readonly property bool on: !modes.view.searching && modes.view.mode === modelData[0]

                width: label.implicitWidth + 24
                height: 28
                radius: 14
                color: on ? Theme.fillHover : "transparent"

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: segment.modelData[1]
                    font.family: Theme.font
                    font.pointSize: Theme.pt(12.5)
                    font.weight: segment.on ? Font.Bold : Font.Normal
                    color: segment.on || mouse.containsMouse ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }
                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modes.view.setMode(segment.modelData[0])
                }
            }
        }
    }
}
