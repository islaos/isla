// The Focus glance's one line: the target glyph in the state's color, "Focus" when `named`, and the state's word.
import QtQuick
import qs.glances.parts
import qs.services.focus
import qs.services.state
import qs.ui
import "words.js" as Words

// Accent while the block is up or the Unlock wait runs, ink while
// paused, dim when off.
Row {
    id: line

    property bool named: false
    readonly property string mode: Words.state(Focus, FocusUnlock)

    spacing: 8

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        color: line.mode === "off" ? Theme.inkDim : line.mode === "paused" ? Theme.ink : Theme.accent
        text: Theme.glyph.focus
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        bold: true
        visible: line.named
        text: qsTrId("glances.focusLine.focus")
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        bold: !line.named
        tnum: true
        color: line.named && line.mode === "off" ? Theme.inkDim : Theme.ink
        text: Words.short(Focus, FocusUnlock)
    }
}
