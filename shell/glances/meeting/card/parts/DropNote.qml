pragma ComponentBehavior: Bound

// The dropped meeting's reply line ("Can't go" or "Reply No" for an invite) and the two note chips.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui
import "../notes.js" as Notes

Column {
    id: drop

    property bool invite: false
    property string note: ""

    signal notePicked(string text)

    spacing: 5

    Row {
        spacing: 5

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.danger
            text: CalGlyph.closeCircle
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            color: Theme.danger
            text: drop.invite ? qsTrId("glances.dropNote.replyNo") : qsTrId("glances.dropNote.cantGo")
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            size: 12
            color: Theme.inkFaint
            text: qsTrId("glances.dropNote.note")
        }
    }
    Flow {
        width: parent.width
        spacing: 5

        Repeater {
            model: ["In another meeting", "I'll watch the recording"] // i18n: not text

            delegate: Chip {
                required property string modelData

                small: true
                text: Notes.label(modelData)
                on: drop.note === modelData
                onClicked: drop.notePicked(on ? "" : modelData)
            }
        }
    }
}
