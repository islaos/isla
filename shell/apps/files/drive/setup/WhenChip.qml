// A small rounded choice with an optional glyph, lit when selected.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

Rectangle {
    id: chip

    property string text
    property string glyph
    property bool selected: false

    signal clicked

    implicitWidth: row.implicitWidth + 22
    implicitHeight: 30
    radius: height / 2
    color: selected ? Theme.accentTint : Theme.fill
    border.width: selected ? 1 : 0
    border.color: Theme.accent

    HoverFill {
        color: Theme.fillHover
        under: Theme.fill
        radius: parent.radius
        on: mouse.containsMouse && !chip.selected
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.glyph !== ""
            text: chip.glyph
            size: 14
            color: Theme.ink
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
