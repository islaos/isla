// The scratchpad's bubble and hub tile: the note glyph in the accent; the hub writes the note's first line beside it (NotesGlance.hubText).
import QtQuick
import qs.services.state
import qs.ui

// 32 tall. It holds the note open while it is on screen, so the hub's
// line is the file's.
Item {
    id: mini

    implicitWidth: 18
    implicitHeight: 32

    NotesWatch {
        active: mini.visible
    }

    Glyph {
        anchors.centerIn: parent
        size: 16
        color: Theme.accent
        text: Theme.glyph.noteText
    }
}
