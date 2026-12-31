// A screen tool's result in the pill: the picked color's swatch and hex, or "12 lines copied" from a region, a dim line after it and the dwell ring.
import QtQuick
import qs.glances.notification
import qs.glances.parts
import qs.services.state
import qs.ui

// HANDOFF "Beyond Noctalia": one line in a 56 tall temporary row, padding
// 0 16 0 20, gap 8. A color: the 14 px swatch (radius 4, a 1 px line
// so white shows on the light pill), the hex 14 bold, "copied, also rgb
// and hsl" 12 dim. Text: `textRecognition` in accent, "12 lines copied",
// "por, eng"; "No text found" with the glyph dim. A failure: `alert` in
// danger and what failed. A tool asked while the other runs: that tool's
// glyph dim and "Another screen tool is running". The ring of its dwell
// 12 after.
TempRow {
    id: row

    readonly property var note: entry && entry.data ? entry.data : ({})
    readonly property bool picked: note.kind === "color"
    readonly property bool failed: note.failed === true
    readonly property bool busy: note.kind === "busy"
    readonly property bool empty: !picked && !failed && !busy && !(note.lines > 0)

    implicitWidth: 20 + line.implicitWidth + 16

    function title() {
        if (busy)
            return qsTrId("glances.toolRow.anotherScreenToolIsRunning");
        if (failed)
            return picked ? qsTrId("glances.toolRow.couldNotPickAColor") : qsTrId("glances.toolRow.couldNotReadText");
        if (picked)
            return note.hex;
        if (empty)
            return qsTrId("glances.toolRow.noTextFound");
        return qsTrId("glances.toolRow.nLineSCopied", note.lines);
    }

    Row {
        id: line

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.picked && !row.failed
            width: 14
            height: 14
            radius: 4
            color: row.note.hex ?? "transparent"
            border.width: 1
            border.color: Theme.line
        }

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.picked || row.failed
            size: 18
            color: row.failed ? Theme.danger : row.empty || row.busy ? Theme.inkDim : Theme.accent
            text: row.failed ? Theme.glyph.alert : !row.busy ? Theme.glyph.textRecognition : row.note.tool === "color" ? Theme.glyph.eyedropper : row.note.tool === "annotate" ? Theme.glyph.pen : row.note.tool === "record" ? Theme.glyph.recordCircle : Theme.glyph.textRecognition
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            tnum: true
            text: row.title()
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.failed && !row.empty && !row.busy
            size: 12
            color: Theme.inkDim
            text: row.picked ? qsTrId("glances.toolRow.copiedAlsoRgbAndHsl") : "por, eng" // i18n: not text
        }

        Item {
            width: 4
            height: 1
        }

        LifeRing {
            anchors.verticalCenter: parent.verticalCenter
            value: row.remaining
            drainMs: row.drainMs
        }
    }
}
