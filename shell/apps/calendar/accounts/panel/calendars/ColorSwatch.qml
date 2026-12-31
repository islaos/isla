// The round swatch at the end of a calendar's row: its colour, and a press opens the colour picker.
import QtQuick
import qs.services.state

Rectangle {
    id: swatch

    // The calendar's name (the accessible label), whether its picker is open and its colour.
    required property string name
    property bool active: false
    property color dot

    signal pick

    anchors.right: parent.right
    anchors.rightMargin: 4
    anchors.verticalCenter: parent.verticalCenter
    width: 26
    height: 26
    radius: 13
    color: mouse.containsMouse || active ? Theme.fillHover : "transparent"

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("calendar.colorSwatch.colorOf").arg(name)
    Accessible.onPressAction: swatch.pick()

    Rectangle {
        anchors.centerIn: parent
        width: 12
        height: 12
        radius: 6
        color: swatch.dot
    }
    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: swatch.pick()
    }
}
