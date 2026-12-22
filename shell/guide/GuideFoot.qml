// The Features map's foot: the selected feature's glyph, name, one line and keys, then the keys that drive the map.
import QtQuick
import qs.services.guide
import qs.services.state
import qs.switcher
import qs.ui
import "../services/guide/features.js" as Registry

// 56 high, radius 22, `raised`, padding 0 16; the glyph 20 in a 24 slot,
// the name 13 bold over the line 12 dim; a hairline before "Enter opens,
// Esc closes" (an entry no list opens says how it shows instead).
Rectangle {
    id: foot

    readonly property var entry: Registry.byId(Guide.selected)
    readonly property var caps: entry ? Registry.keycaps(entry) : []

    component Hint: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    height: 56
    radius: 22
    color: Theme.raised

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: Theme.inkDim
        text: foot.entry ? Theme.glyph[foot.entry.glyph] ?? "" : Theme.glyph.search
    }

    Column {
        x: 52
        width: trail.x - 16 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: foot.entry ? Registry.text(foot.entry.name) : "Nothing to open"
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: foot.entry ? Registry.text(foot.entry.line) : "Try other words."
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: trail

        x: foot.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: foot.caps

            delegate: Keycap {
                required property string modelData

                anchors.verticalCenter: parent.verticalCenter
                key: modelData
            }
        }
        Hint {
            visible: foot.caps.length === 0 && (foot.entry?.hint ?? "") !== ""
            text: Registry.text(foot.entry?.hint)
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: foot.caps.length > 0 || (foot.entry?.hint ?? "") !== ""
            width: 13
            height: 24
            color: "transparent"

            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: 24
                color: Theme.line
            }
        }
        Keycap {
            anchors.verticalCenter: parent.verticalCenter
            visible: foot.entry !== null && foot.entry.opens !== false
            key: "Enter"
        }
        Hint {
            visible: foot.entry !== null && foot.entry.opens !== false
            text: "opens"
            rightPadding: 8
        }
        Keycap {
            anchors.verticalCenter: parent.verticalCenter
            key: "Esc"
        }
        Hint {
            text: "closes"
        }
    }
}
