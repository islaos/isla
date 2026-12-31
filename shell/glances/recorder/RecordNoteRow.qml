// How a recording ended, in the pill: "Recording saved" (or "Recording stopped early", the recorder having ended by itself) with Open (Isla Viewer), Show in Files and Copy path, or why it could not record, and the dwell ring.
import QtQuick
import "../../services/recorder/record-state.js" as State
import qs.apps.files
import qs.apps.viewer
import qs.glances.notification
import qs.glances.parts
import qs.services.clipboard
import qs.services.state
import qs.ui

// A 56 tall temporary row, padding 0 16 0 20, gap 8 (the screen tools'
// result row). Saved: `recordCircle` in the accent, "Recording saved" 14
// bold, then three small buttons (Open, in Isla Viewer, first, or Isla
// Files on the file when the viewer does not open it); any closes
// the row. Ended by itself with frames on disk: `alert` in attention and
// "Recording stopped early", the same three buttons. Failed: `alert` in
// danger, "Could not record the screen" and the recorder's reason dim,
// elided at 260. The ring of its dwell 12 after.
TempRow {
    id: row

    readonly property var note: entry && entry.data ? entry.data : ({})
    readonly property bool saved: note.saved === true
    readonly property bool early: saved && note.early === true

    implicitWidth: 20 + line.implicitWidth + 16

    function done() {
        if (row.temps)
            row.temps.dismiss(row.key);
    }

    Row {
        id: line

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            color: row.early ? Theme.attention : row.saved ? Theme.accent : Theme.danger
            text: row.saved && !row.early ? Theme.glyph.recordCircle : Theme.glyph.alert
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: row.early ? qsTrId("glances.recordNoteRow.recordingStoppedEarly") : row.saved ? qsTrId("glances.recordNoteRow.recordingSaved") : qsTrId("glances.recordNoteRow.couldNotRecordTheScreen")
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.saved && text !== ""
            width: Math.min(implicitWidth, 260)
            elide: Text.ElideRight
            size: 12
            color: Theme.inkDim
            text: State.said(row.note.error ?? "")
            textFormat: Text.PlainText
        }
        Item {
            visible: row.saved
            width: 4
            height: 1
        }
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.saved
            size: "sm"
            text: qsTrId("glances.recordNoteRow.open")
            onClicked: {
                if (Viewer.open(row.note.file, "") !== "opened")
                    Files.show("items", [row.note.file]);
                row.done();
            }
        }
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.saved
            size: "sm"
            text: Files.appOff ? qsTrId("glances.recordNoteRow.showInFolder") : qsTrId("glances.recordNoteRow.showInFiles")
            onClicked: {
                Files.show("items", [row.note.file]);
                row.done();
            }
        }
        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.saved
            size: "sm"
            text: qsTrId("glances.recordNoteRow.copyPath")
            onClicked: Clipboard.copyText(row.note.file, () => row.done())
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
