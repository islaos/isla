pragma ComponentBehavior: Bound

// Setup card notes: an ended session or a sign-in error, each with its glyph.
import QtQuick
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Repeater {
    id: root

    delegate: Row {
        id: line

        required property var modelData

        width: root.width
        spacing: 6

        Glyph {
            height: 18
            size: 13
            color: line.modelData.danger ? Theme.danger : Theme.ink
            text: line.modelData.glyph
        }
        Text {
            width: line.width - 19
            wrapMode: Text.WordWrap
            lineHeight: Math.round(18 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: line.modelData.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: line.modelData.danger ? Theme.danger : Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
