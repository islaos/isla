// The pairing card's head: the Bluetooth glyph in a 44 px accent tile, the question in bold and the line that says what to check.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Slice 3": a 44 px square, radius 14, `accentTint`, with
// `bluetooth` 22 in the accent; 16 to its right the title (15 bold) over
// the line (13 dim), 8 apart, both on 20 px lines and wrapping. The title
// names the device in its own words, so both are plain text. Heros sits
// lower in a fixed QML line than in CSS's half leading: measured against
// the concept, the title moves up 1 px and the line 2 px.
Item {
    id: head

    property string title
    property string text

    implicitHeight: Math.max(44, words.implicitHeight)

    Rectangle {
        width: 44
        height: 44
        radius: 14
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 22
            color: Theme.accent
            text: Theme.glyph.bluetooth
        }
    }

    Column {
        id: words

        x: 44 + 16
        y: -1
        width: head.width - x
        spacing: 7

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: Math.round(20 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: head.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            lineHeight: Math.round(20 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: head.text
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
