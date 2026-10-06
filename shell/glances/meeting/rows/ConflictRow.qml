// Two meetings at once: a danger calendar tile, "2 reuniões às 14:00" over both titles, and Escolher.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state

// Mock .f-meet-conflict (56 tall, radius 26): padding 0 12 0 10, gap 12;
// Escolher is a 32 px pill on fill hover (13 bold, 6 px further) that
// opens the choice (LiveChoice).
Item {
    id: conflict

    signal choose

    implicitWidth: 10 + tile.width + 12 + lines.implicitWidth + 12 + 6 + pick.width + 12
    implicitHeight: 56

    AppTile {
        id: tile

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        glyph: LiveStyle.calendarAlert
        tone: Theme.danger
    }

    MeetLines {
        id: lines

        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        dot: false
        title: "2 reuniões às " + LiveMeeting.start
        sub: LiveMeeting.options.map(o => o.title).join(" e ")
    }

    Rectangle {
        id: pick

        x: parent.width - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        width: label.implicitWidth + 28
        height: 32
        radius: 16
        color: mouse.containsMouse ? Qt.alpha(Theme.ink, 0.22) : Theme.fillHover

        Text {
            id: label

            anchors.centerIn: parent
            text: "Escolher"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: conflict.choose()
        }
    }
}
