// One attendee of the detail pane (30 px): initials avatar, name ("You" for me), Organizer or the answer, and the answer's mark.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../core/dates.js" as Dates
import "../compose/glyphs.js" as G

Item {
    id: row

    required property var person
    readonly property string response: person.response || "needsAction"

    implicitHeight: Math.max(30, texts.implicitHeight + 2)

    Avatar {
        id: avatar

        anchors.verticalCenter: parent.verticalCenter
        name: row.person.name
        size: 24
    }
    Column {
        id: texts

        anchors.left: avatar.right
        anchors.leftMargin: 7
        anchors.right: mark.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            width: parent.width
            text: row.person.self ? qsTrId("calendar.personRow.you") : row.person.name
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            lineHeight: Math.round(15 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: row.person.organizer ? qsTrId("calendar.personRow.organizer") : Dates.rsvpLabel(row.response)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            lineHeight: Math.round(14 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: row.person.organizer ? Theme.accent : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Glyph {
        id: mark

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: G.RSVP[row.response] || G.clock
        size: 14
        color: row.response === "accepted" ? Theme.success : row.response === "declined" ? Theme.danger : Theme.inkFaint
    }
}
