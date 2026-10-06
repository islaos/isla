// One meeting in the choice: its colour bar, time span, title, link or place, who is invited, and Ir nesta.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state
import qs.ui

// Mock .x-cf-card: the fill, radius 20, padding 14 14 12 18, gap 6; a
// 4 px bar in the calendar's colour 14 px from the top and bottom; the
// time 12 dim, the title 15 bold, the meta 12.5 dim after a 14 px glyph,
// up to three 20 px pictures and "6 convidados" (margin 4 0 6), Ir nesta
// as wide as the card.
Rectangle {
    id: option

    property var event: null

    signal picked

    readonly property var people: event && event.attendees ? event.attendees : []

    implicitHeight: column.implicitHeight + 26
    radius: 20
    color: Theme.fill
    clip: true

    Rectangle {
        y: 14
        width: 4
        height: parent.height - 28
        radius: 2
        color: option.event && option.event.color ? option.event.color : Theme.accent
    }

    Column {
        id: column

        x: 18
        y: 14
        width: parent.width - 32
        spacing: 6

        Text {
            text: option.event ? LiveStyle.hm(option.event.start) + " a " + LiveStyle.hm(option.event.end) : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: option.event ? option.event.title : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Row {
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 14
                color: Theme.inkDim
                text: option.event && (option.event.meetUrl || option.event.meetCode) ? LiveStyle.videoOutline : LiveStyle.mapMarker
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: option.event ? (option.event.meetUrl || option.event.meetCode ? "Google Meet" : option.event.location ?? "") : ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
        Item {
            width: parent.width
            height: 28

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Avatars {
                    anchors.verticalCenter: parent.verticalCenter
                    people: option.people
                    size: 20
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: option.people.length + (option.people.length === 1 ? " convidado" : " convidados")
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
        }
        PillButton {
            width: parent.width
            label: "Ir nesta"
            onClicked: option.picked()
        }
    }
}
