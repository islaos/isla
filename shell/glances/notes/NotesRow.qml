// The scratchpad's row in the pill, for a user who puts it there: the note glyph in the accent and the note's first line, or "Scratchpad" while it is empty.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.notes
import qs.services.state
import qs.ui

// 32 tall, padding 0 14, 8 between; the line elides at 240. It holds the
// note open only while it is on screen.
GlanceRow {
    id: row

    springSize: true
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    NotesWatch {
        active: row.visible
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: Theme.glyph.noteText
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 240)
            elide: Text.ElideRight
            bold: true
            text: Notes.firstLine || qsTrId("glances.notesRow.scratchpad")
            textFormat: Text.PlainText
        }
    }
}
