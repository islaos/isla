// The meeting at T-10 (calendar LiveArrive): tile, title and "14:00, Google Meet, 6 pessoas", the countdown chip and the fuse.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state

// Mock .f-meet-t10 (56 tall, radius 26): padding 0 16 0 10, gap 12; the
// video tile 36 in the calendar colour, the two lines, and 8 px further a
// 30 px accent chip (radius 15, padding 0 12 0 6, gap 7) with an 18 px
// ring that empties as the start nears and "em 9:12" bold. A 2 px fuse
// fills along the bottom, 26 px in from each end.
Item {
    id: arrive

    readonly property real remaining: Math.max(0, LiveMeeting.lead)

    implicitWidth: 10 + tile.width + 12 + lines.implicitWidth + 12 + 8 + chip.width + 16
    implicitHeight: 56

    AppTile {
        id: tile

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        glyph: LiveStyle.video
        tone: LiveMeeting.tone
    }

    MeetLines {
        id: lines

        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        title: LiveMeeting.event ? LiveMeeting.event.title : ""
        sub: LiveMeeting.start + ", " + LiveMeeting.app + ", " + LiveMeeting.attendees.length + " pessoas"
    }

    Rectangle {
        id: chip

        x: parent.width - 16 - width
        anchors.verticalCenter: parent.verticalCenter
        width: count.implicitWidth + 18
        height: 30
        radius: 15
        color: Qt.alpha(Theme.accent, 0.16)

        Row {
            id: count

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            CountRing {
                anchors.verticalCenter: parent.verticalCenter
                progress: arrive.remaining / 600
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "em " + LiveStyle.clockText(arrive.remaining)
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.accent
                renderType: Theme.textRendering
            }
        }
    }

    Rectangle {
        x: 26
        y: parent.height - height
        width: parent.width - 52
        height: 2
        radius: 1
        color: Theme.fill

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, (600 - arrive.remaining) / 600))
            height: 2
            radius: 1
            color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: 900
                }
            }
        }
    }
}
