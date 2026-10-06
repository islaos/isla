// The waiting room's inner block: who accepted and the RSVP counts, the Meet code with copy, the account it opens with.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.state
import qs.ui

// Mock .x-ps-room: the fill, radius 22, padding 12, gap 10. Up to four
// 26 px pictures and "4 confirmaram, 1 talvez, 1 recusou" (12.5 dim, the
// first part bold ink); the code line (12.5, glyph dim, the address in
// ink, a 28 px copy button that shows a check for 1.5 s); "Abre no
// navegador como <account>" 11.5 faint. The Calendar API has no presence,
// camera or mic, so none are shown.
Rectangle {
    id: block

    readonly property var event: LiveMeeting.event
    readonly property string link: LiveMeeting.link
    property bool copied: false

    implicitHeight: column.implicitHeight + 24
    radius: 22
    color: Theme.fill

    Column {
        id: column

        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        Row {
            x: 2
            height: 28
            spacing: 10

            Avatars {
                anchors.verticalCenter: parent.verticalCenter
                people: LiveMeeting.going
                size: 26
                max: 4
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.StyledText
                text: "<b><font color=\"" + Theme.ink + "\">" + LiveMeeting.going.length + " confirmaram</font></b>, " + LiveMeeting.maybe + " talvez, " + LiveMeeting.declined + " recusou"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Item {
            visible: block.link !== ""
            width: parent.width
            height: 28

            Glyph {
                id: cam

                x: 2
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                color: Theme.inkDim
                text: LiveStyle.videoOutline
            }
            Text {
                x: cam.x + cam.width + 8
                width: copy.x - 8 - x
                anchors.verticalCenter: parent.verticalCenter
                text: block.link
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.features: {
                    "tnum": 1
                }
                color: Theme.ink
                renderType: Theme.textRendering
            }
            PillButton {
                id: copy

                x: parent.width - 2 - width
                width: 28
                height: 28
                pad: 0
                glyph: block.copied ? Theme.glyph.check : LiveStyle.copy
                label: ""
                onClicked: {
                    LiveMeeting.copyLink();
                    block.copied = true;
                    copiedTimer.restart();
                }
                Accessible.name: "Copiar link do Meet"
            }
        }

        Text {
            x: 2
            // The mock's 11.5 px line box (16).
            height: 16
            verticalAlignment: Text.AlignVCenter
            visible: block.event !== null && (block.event.account ?? "") !== ""
            text: "Abre no navegador como " + (block.event ? block.event.account : "")
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Timer {
        id: copiedTimer

        interval: 1500
        onTriggered: block.copied = false
    }
}
