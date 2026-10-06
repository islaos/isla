// A calendar chip (mock .c-chip): 28 tall on the fill, optional glyph in its own colour; `on` paints it in the accent.
import QtQuick
import qs.services.state
import qs.ui

// Padding 0 12, gap 6, 12.5 px, glyph 15; `small` is the choice's note
// chip (24 tall, padding 0 9, 11.5 px). Clickable when `clickable`.
Item {
    id: chip

    property string text
    property string glyph
    property color glyphColor: Theme.ink
    property bool on: false
    property bool small: false
    property bool clickable: true

    signal clicked

    implicitHeight: small ? 24 : 28
    implicitWidth: line.implicitWidth + (small ? 18 : 24)

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.checkable: true
    Accessible.checked: on
    Accessible.onPressAction: chip.clicked()

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: chip.on ? Theme.accent : mouse.containsMouse ? Theme.fillHover : Theme.fill
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.glyph !== ""
            size: 15
            color: chip.on ? Theme.inkOnAccent : chip.glyphColor
            text: chip.glyph
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            size: chip.small ? 11.5 : 12.5
            bold: chip.on
            color: chip.on ? Theme.inkOnAccent : Theme.ink
            text: chip.text
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: chip.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
