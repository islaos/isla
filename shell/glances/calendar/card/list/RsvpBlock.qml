pragma ComponentBehavior: Bound

// The peek's RSVP block: which address answers ("Reply as ...") and Yes / Maybe / No; a read-only (ICS) calendar says to answer in Google Calendar.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import qs.services.state

// Gap 6. The answer always leaves from the address that was invited
// (invitedAs, else the account); the chip on is the current answer.
Column {
    id: block

    // The model's peek item: event, invite, response.
    property var item

    signal answered(string response)

    readonly property var event: item.event

    width: parent ? parent.width : 0
    spacing: 6

    PeekLine {
        visible: block.event.readOnly === true
        glyph: CalGlyph.lockOutline
        glyphColor: Theme.inkFaint

        CalText {
            Layout.fillWidth: true
            size: 12.5
            color: Theme.inkFaint
            elide: Text.ElideRight
            text: qsTrId("glances.rsvpBlock.readOnlyIcsReplyIn")
        }
    }
    PeekLine {
        visible: block.event.readOnly !== true

        AccountMark {
            Layout.preferredWidth: 14
            event: block.event
            force: true
        }
        CalText {
            Layout.fillWidth: true
            size: 12.5
            color: Theme.inkFaint
            elide: Text.ElideRight
            text: (block.item.invite ? qsTrId("glances.rsvpBlock.replyAs") : qsTrId("glances.rsvpBlock.repliedAs")).arg(block.event.invitedAs || block.event.account || "")
        }
    }
    Row {
        visible: block.event.readOnly !== true
        spacing: 6

        Repeater {
            model: [
                {
                    value: "accepted",
                    label: qsTrId("glances.rsvpBlock.yes"),
                    glyph: CalGlyph.check
                },
                {
                    value: "tentative",
                    label: qsTrId("glances.rsvpBlock.maybe"),
                    glyph: CalGlyph.helpCircle
                },
                {
                    value: "declined",
                    label: qsTrId("glances.rsvpBlock.no"),
                    glyph: CalGlyph.close
                }
            ]

            delegate: Chip {
                required property var modelData

                text: modelData.label
                glyph: modelData.glyph
                on: block.item.response === modelData.value
                onClicked: block.answered(modelData.value)
            }
        }
    }
}
