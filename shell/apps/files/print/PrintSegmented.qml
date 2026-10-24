pragma ComponentBehavior: Bound
// Segmented control picking one of a few options, for the print and scan sheets.
import QtQuick
import qs.services.state

// One choice out of a few, side by side on a fill (color or black and
// white, resolution, format). Used by the print and scan sheets.
Rectangle {
    id: control

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    // [{"value": any, "label": string}]
    property var options: []
    property var value
    property real size: 30

    signal picked(var value)

    implicitWidth: row.implicitWidth + 6
    implicitHeight: size
    radius: height / 2
    color: Theme.fill
    enabled: available
    opacity: available ? 1 : 0.4

    Row {
        id: row

        x: 3
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: control.options

            Rectangle {
                id: segment

                required property var modelData
                readonly property bool on: modelData.value === control.value

                width: label.implicitWidth + Math.round(control.size * 0.8)
                height: control.size - 6
                radius: height / 2
                color: on ? Theme.accentTint2 : (mouse.containsMouse ? Theme.fill : "transparent")
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checked: on

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(Math.round(control.size * 0.43))
                    font.weight: segment.on ? Font.Bold : Font.Normal
                    color: segment.on ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: control.picked(segment.modelData.value)
                }
            }
        }
    }
}
