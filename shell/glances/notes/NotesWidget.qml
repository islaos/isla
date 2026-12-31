pragma ComponentBehavior: Bound

// The scratchpad widget: how many lines (S), the first one (Wide) or the first few (Large).
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.notes
import qs.services.state

SizedWidget {
    id: widget

    readonly property var lines: Notes.text.split("\n").filter(l => l.trim() !== "")

    NotesWatch {
        active: widget.live
    }

    smallForm: Component {
        TileStat {
            glyph: Theme.glyph.noteText
            glyphColor: Theme.accent
            value: qsTrId("glances.notesWidget.nLineS", widget.lines.length)
            title: qsTrId("glances.notesWidget.note")
        }
    }

    wideForm: Component {
        WideLine {
            title: widget.lines[0] ?? qsTrId("glances.notesWidget.nothingWrittenYet")
            sub: qsTrId("glances.notesWidget.scratchpad")
        }
    }

    largeForm: Component {
        Column {
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 4

            Label {
                size: 11
                color: Theme.inkDim
                text: qsTrId("glances.notesWidget.scratchpad")
            }

            Label {
                width: parent.width
                maximumLineCount: 5
                elide: Text.ElideRight
                wrapMode: Text.Wrap
                size: 13
                text: widget.lines.length > 0 ? widget.lines.slice(0, 5).join("\n") : qsTrId("glances.notesWidget.nothingWrittenYet")
                textFormat: Text.PlainText
            }
        }
    }
}
