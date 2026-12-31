// The waiting room's block (mock .cl-block): who answered and the RSVP counts, the Meet code with copy, the account the browser opens as.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../calendar/widgets/fmt.js" as Fmt
import "../../calendar/widgets/people/people.js" as People

// The fill, radius 22, padding 12 12 11, gap 9. RSVP line (min 26, gap
// 10, 12.5 dim): five 24 px initials discs and Fmt.rsvpSummary. Code line
// (28, gap 8, 13 tabular): video_outline 16 dim in a 24 box, the address
// faint with the code bold, the copy button at the end (a green check for
// 1.5 s). Account line (gap 8, 11.5 faint): open_in_new 13 in a 24 box.
Rectangle {
    id: block

    property var event: null
    property bool copied: false

    readonly property string code: event ? (event.meetCode || Fmt.meetAddress(event).replace(/^meet\.google\.com\//, "")) : ""

    implicitHeight: column.implicitHeight + 23
    radius: 22
    color: Theme.fill

    Column {
        id: column

        x: 12
        y: 12
        width: parent.width - 24
        spacing: 9

        Row {
            height: Math.max(26, faces.implicitHeight, rsvp.implicitHeight)
            spacing: 10

            Faces {
                id: faces

                anchors.verticalCenter: parent.verticalCenter
                event: block.event
                max: 5
                size: 24
            }
            CalText {
                id: rsvp

                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, column.width - faces.width - 10)
                size: 12.5
                color: Theme.inkDim
                elide: Text.ElideRight
                text: People.rsvpSummary(block.event)
            }
        }

        Item {
            width: parent.width
            height: Math.max(28, code.implicitHeight)

            Glyph {
                id: cam

                width: 24
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: Theme.inkDim
                text: CalGlyph.videoOutline
            }
            CalText {
                id: code

                x: cam.width + 8
                width: copy.x - 8 - x
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                tnum: true
                elide: Text.ElideRight
                textFormat: Text.StyledText
                text: "<font color=\"" + Theme.inkFaint + "\">meet.google.com/</font><b>" + block.code + "</b>" // i18n: not text
            }
            IconButton {
                id: copy

                x: parent.width - width
                anchors.verticalCenter: parent.verticalCenter
                size: "sm"
                bare: true
                dim: true
                tint: block.copied ? Theme.success : Theme.inkDim
                glyph: block.copied ? CalGlyph.check : CalGlyph.copy
                label: qsTrId("glances.roomBlock.copyLink")
                onClicked: {
                    Calendar.copyLink(block.event.id);
                    block.copied = true;
                    copiedTimer.restart();
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8

            Glyph {
                width: 24
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                color: Theme.inkFaint
                text: CalGlyph.openInNew
            }
            CalText {
                width: parent.width - 32
                anchors.verticalCenter: parent.verticalCenter
                size: 11.5
                color: Theme.inkFaint
                elide: Text.ElideRight
                text: qsTrId("glances.roomBlock.opensInTheBrowserAs").arg(block.event ? block.event.account || "" : "")
            }
        }
    }

    Timer {
        id: copiedTimer

        interval: 1500
        onTriggered: block.copied = false
    }
}
