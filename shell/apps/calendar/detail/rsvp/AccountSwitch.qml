pragma ComponentBehavior: Bound
// The small Trabalho | Pessoal segmented control of the RSVP bar, when both of my accounts are invited.
import QtQuick
import qs.services.state

Rectangle {
    id: control

    // [{ id, label }]
    property var options: []
    property string value

    signal picked(string id)

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 26
    radius: 13
    color: Theme.fill

    Row {
        id: row

        x: 3
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Repeater {
            model: control.options

            Rectangle {
                id: segment

                required property var modelData
                readonly property bool on: modelData.id === control.value

                width: label.implicitWidth + 20
                height: 20
                radius: 10
                color: on ? Theme.fillHover : "transparent"
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: on

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    font.weight: segment.on ? Font.Bold : Font.Normal
                    color: segment.on ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: control.picked(segment.modelData.id)
                }
            }
        }
    }
}
