pragma ComponentBehavior: Bound

// The waiting room's decline block: a note for the organizer (three single-select chips) and the account the answer goes from.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.meeting.live
import qs.services.state
import qs.ui
import "../live/markup.js" as Markup
import "notes.js" as Notes
import "../../../services/i18n/fill.js" as Fill

// Mock declineBlock in the .cl-block (fill, radius 22, padding 12 12 11,
// gap 9): the head line (min 26, gap 8, 12.5 dim; reply 15 in a 24 box,
// the organizer bold ink, "the organizer" when it is me or nobody), the
// chips (wrap, gap 6; picking the lit one clears it) and "Replies as
// <account>" after the account glyph (11.5 faint).
Rectangle {
    id: block

    property var event: null

    readonly property var organizer: event ? event.organizer : null
    readonly property string who: organizer && !organizer.self && (organizer.name || organizer.email) ? (organizer.name || organizer.email) : ""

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
            width: parent.width
            height: Math.max(26, line.implicitHeight)
            spacing: 8

            Glyph {
                width: 24
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.inkDim
                text: CalGlyph.reply
            }
            CalText {
                id: line

                width: parent.width - 32
                anchors.verticalCenter: parent.verticalCenter
                size: 12.5
                color: Theme.inkDim
                elide: Text.ElideRight
                textFormat: Text.StyledText
                text: block.who ? Fill.fill(qsTrId("glances.declineBlock.tellWithANoteOptional"), [Markup.tint(block.who, Theme.ink, true)]) : qsTrId("glances.declineBlock.tellTheOrganizerWithA")
            }
        }

        Flow {
            width: parent.width
            spacing: 6

            Repeater {
                model: ["5 min late", "In another meeting", "I'll watch the recording"] // i18n: not text

                delegate: Chip {
                    required property string modelData

                    text: Notes.label(modelData)
                    on: LiveMeeting.note === modelData
                    onClicked: LiveMeeting.note = on ? "" : modelData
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
                text: block.event && block.event.accountGlyph ? block.event.accountGlyph : CalGlyph.briefcase
            }
            CalText {
                width: parent.width - 32
                anchors.verticalCenter: parent.verticalCenter
                size: 11.5
                color: Theme.inkFaint
                elide: Text.ElideRight
                text: Fill.fill(qsTrId("glances.declineBlock.repliesAs"), [block.event ? block.event.invitedAs || block.event.account || "" : ""])
            }
        }
    }
}
