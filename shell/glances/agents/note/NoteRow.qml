// A finished or failed agent in the pill: its project tile, title, "Done in 2m 14s" and workspace (or the error), and the dwell ring.
import QtQuick
import qs.glances.agents.parts
import qs.glances.notification
import qs.glances.parts
import qs.services.state
import qs.ui
import "../live/agents.js" as A

// 56 tall (a temporary glance), padding 0 16 0 9, gap 12: the 38 px
// project tile, the title (14 bold) over "Done in 2m 14s" and the
// workspace (faint), or the error in red, then the green check (red
// cross) and the 18 px ring of its dwell. "N agents finished" shows the
// star instead of a project.
TempRow {
    id: row

    readonly property var note: entry && entry.data ? entry.data : ({})
    readonly property bool failed: note.kind === "failed"
    readonly property bool many: note.kind === "many"

    implicitWidth: Math.min(440, 9 + line.implicitWidth + 16)

    Row {
        id: line

        x: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        AgentTile {
            anchors.verticalCenter: parent.verticalCenter
            project: row.note.project || row.note.workspace || ""
            spark: row.many
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Label {
                width: Math.min(implicitWidth, 280)
                elide: Text.ElideRight
                bold: true
                text: row.note.title ?? ""
            }
            Row {
                spacing: 8

                Label {
                    width: Math.min(implicitWidth, row.failed ? 280 : 160)
                    elide: Text.ElideRight
                    size: 12.5
                    color: row.failed ? Theme.danger : Theme.inkDim
                    text: row.many ? "Open the overview" : row.failed ? (row.note.error || "Failed") : row.note.durationMs > 0 ? "Done in " + A.duration(row.note.durationMs) : "Done"
                }
                Label {
                    width: Math.min(implicitWidth, 120)
                    visible: !row.failed && !row.many
                    elide: Text.ElideRight
                    size: 12.5
                    color: Theme.inkFaint
                    text: row.note.workspace ?? ""
                }
            }
        }

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            color: row.failed ? Theme.danger : Theme.success
            text: row.failed ? Theme.glyph.close : Theme.glyph.check
        }

        LifeRing {
            anchors.verticalCenter: parent.verticalCenter
            value: row.remaining
            drainMs: row.drainMs
        }
    }
}
