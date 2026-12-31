// One calendar in the panel: a checkbox in its colour (show or hide), its name, a "read only" tag and the swatch that opens the colour picker.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts
import qs.ui.motion

Rectangle {
    id: row

    required property var calendar
    property bool on: calendar.visible
    property bool readOnly: calendar.readOnly
    property bool picking: false

    signal toggle
    signal pick

    implicitHeight: 34
    radius: 12
    color: hover.hovered ? Theme.fill : "transparent"

    HoverHandler {
        id: hover
    }

    Rectangle {
        id: box

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 5
        color: "transparent"
        border.width: row.on ? 0 : 2
        border.color: row.calendar.color

        Accessible.role: Accessible.CheckBox
        Accessible.name: qsTrId("calendar.calendarRow.show").arg(row.calendar.name)
        Accessible.checkable: true
        Accessible.checked: row.on
        Accessible.onPressAction: row.toggle()

        // The checked fill fades in by opacity, over the empty box.
        HoverFill {
            anchors.fill: parent
            radius: parent.radius
            color: row.calendar.color
            on: row.on
            duration: 120

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Glyph {
            anchors.centerIn: parent
            visible: row.on
            text: Icons.check
            size: 13
            color: Theme.sheet
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: row.toggle()
        }
    }

    Text {
        anchors.left: box.right
        anchors.leftMargin: 10
        anchors.right: tag.visible ? tag.left : swatch.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: row.calendar.name
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: row.on ? Theme.ink : Theme.inkFaint
        renderType: Theme.textRendering
    }

    ReadOnlyTag {
        id: tag

        anchors.right: swatch.left
        anchors.rightMargin: 10
        visible: row.readOnly
    }

    ColorSwatch {
        id: swatch

        dot: row.calendar.color
        name: row.calendar.name
        active: row.picking
        onPick: row.pick()
    }
}
