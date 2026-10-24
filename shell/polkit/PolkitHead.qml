// The polkit dialog's head: the shield in its 44 px tile, the title (what program wants to do what, wrapping) and the line under it (where it came from, what to do).
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Slice 13": a 44 px square, radius 14, `accentTint`, with
// `shieldLock` 22 in `accent`; 16 to the text. Title `fs(15)` bold, line
// height 20, wraps; text `fs(13)` `inkDim`, 8 under it. Both are plain
// text: the title carries a process's own name.
Item {
    id: head

    property string title
    property string text

    implicitHeight: Math.max(tile.height, texts.implicitHeight)

    Rectangle {
        id: tile

        width: 44
        height: 44
        radius: 14
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 22
            color: Theme.accent
            text: Theme.glyph.shieldLock
        }
    }

    Column {
        id: texts

        x: tile.width + 16
        width: head.width - x
        spacing: 8

        Text {
            width: parent.width
            text: head.title
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            lineHeightMode: Text.FixedHeight
            lineHeight: 20
            color: Theme.ink
            renderType: Theme.textRendering

            Accessible.role: Accessible.Heading
        }
        Text {
            width: parent.width
            text: head.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
