// The pick bar's filter chip: the current filter name, opening the app's list of filters.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

Rectangle {
    id: chip

    property string name
    signal opened(real x, real y)

    width: row.implicitWidth + 28
    height: 34
    radius: 17
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("files.filterChip.filter").arg(name)

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.filter
            size: 15
            color: Theme.inkDim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 130)
            text: chip.name
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Medium
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.chevronDown
            size: 12
            color: Theme.inkDim
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.opened(chip.width, 0)
    }
}
