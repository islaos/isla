// A blocked app's note in the pill: the target glyph in the accent, "Discord is blocked", "until 18:00" dim, and the dwell ring.
import QtQuick
import qs.glances.notification
import qs.glances.parts
import qs.services.state
import qs.ui

// A 56 tall temporary row like the screen tools' (ToolRow): padding 0 16
// 0 20, gap 8, the 18 px glyph, the name 14 bold, the time 12 dim, the
// ring of its 5 s dwell 12 after.
TempRow {
    id: row

    readonly property var note: entry && entry.data ? entry.data : ({})

    implicitWidth: 20 + line.implicitWidth + 16

    Row {
        id: line

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            color: Theme.accent
            text: Theme.glyph.focus
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            textFormat: Text.PlainText
            text: row.note.name ? qsTrId("glances.focusBlockRow.isBlocked").arg(row.note.name) : qsTrId("glances.focusBlockRow.thisAppIsBlocked")
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: (row.note.until ?? "") !== ""
            size: 12
            tnum: true
            color: Theme.inkDim
            text: qsTrId("glances.focusBlockRow.until").arg(row.note.until)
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
