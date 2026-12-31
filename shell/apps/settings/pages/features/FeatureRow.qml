pragma ComponentBehavior: Bound

// One feature in the Settings app's Features: its glyph, name and one line, a New mark while it is new, and its keys as keycaps (or the words that stand for them); a click opens it.
import QtQuick
import qs.control.parts
import qs.services.guide
import qs.services.state
import qs.switcher
import "../../../../services/guide/features.js" as Registry

// A compact Control center row (48 high): the trailing New mark is 11
// bold accent on the accent tint, radius 6, padding 0 6; the keycaps 4
// apart. A feature no list opens (`opens: false`) never lights.
ListRow {
    id: row

    required property var entry
    readonly property var caps: Registry.keycaps(entry)
    readonly property bool fresh: Guide.isNew(entry.id)

    compact: true
    glyph: Theme.glyph[entry.glyph] ?? ""
    glyphColor: Theme.inkDim
    title: Registry.text(entry.name)
    sub: Registry.text(entry.line)
    hoverable: entry.opens !== false
    trailing: Component {
        Row {
            spacing: 4

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.fresh
                width: mark.implicitWidth + 12
                height: 18
                radius: 6
                color: Theme.accentTint

                Text {
                    id: mark

                    anchors.centerIn: parent
                    text: qsTrId("settings.featureRow.new")
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.Bold
                    color: Theme.accent
                    renderType: Theme.textRendering
                }
            }
            Item {
                visible: row.fresh && row.caps.length > 0
                width: 4
                height: 1
            }
            Repeater {
                model: row.caps

                delegate: Keycap {
                    required property string modelData

                    anchors.verticalCenter: parent.verticalCenter
                    key: modelData
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.caps.length === 0 && (row.entry.hint ?? "") !== ""
                text: Registry.text(row.entry.hint)
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
