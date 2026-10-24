// One of Annotate's four ink colors: a 20 px dot in a 28 px slot, the chosen one ringed in ink 2 px out past a 2 px gap of the toolbar.
import QtQuick
import qs.services.state

// HANDOFF: four 20 px color dots, the selected one with a 2 px `sheet` gap
// then 2 px `ink`. The gap is left empty, so it is the toolbar's own body
// whatever its mix of rest and sheet. A white dot on a light toolbar gets a
// hairline `line` edge to be seen at all.
Item {
    id: dot

    property color tint
    property string label
    property bool on: false

    signal clicked

    implicitWidth: 28
    implicitHeight: 28

    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.checked: on
    Accessible.onPressAction: clicked()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: dot.on
    }

    Rectangle {
        anchors.centerIn: parent
        width: 20
        height: 20
        radius: 10
        color: dot.tint
        border.width: !Theme.dark && dot.tint.hslLightness > 0.9 ? 1 : 0
        border.color: Theme.line
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: dot.clicked()
    }
}
