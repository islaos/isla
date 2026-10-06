// What an ear says: the app icon (or a glyph, or a ringing call's green phone) and the sender, bold and elided at 160 px.
import QtQuick
import qs.services.state
import qs.ui

// SPEC 2.5, at 100% notification size: icon 18, sender 13 bold elided at
// 160, 8 apart. A ringing call shows the mock's 20 px green circle with its
// glyph (the success fill). Every size is multiplied by k (Theme.notice).
Row {
    id: row

    required property var entry
    readonly property real k: Theme.notice
    readonly property int iconSize: Math.round(18 * k)

    spacing: Math.round(8 * k)

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: row.entry.ring ? Math.round(20 * row.k) : row.iconSize
        height: width

        Rectangle {
            anchors.fill: parent
            visible: row.entry.ring === true
            radius: width / 2
            color: Theme.successFill

            Glyph {
                anchors.centerIn: parent
                size: Math.round(12 * row.k)
                color: Theme.inkOnSuccess
                text: row.entry.glyph || String.fromCodePoint(0xF03F2)
            }
        }

        Artwork {
            anchors.fill: parent
            visible: !row.entry.ring && (row.entry.icon || "") !== ""
            size: row.iconSize
            icon: true
            source: row.entry.icon || ""
            fallback: row.entry.glyph || Theme.glyph.bell
        }

        Glyph {
            anchors.centerIn: parent
            visible: !row.entry.ring && (row.entry.icon || "") === ""
            size: Math.round(15 * row.k)
            color: Theme.accent
            text: row.entry.glyph || Theme.glyph.bell
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.round(160 * row.k))
        text: row.entry.title || ""
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13 * row.k)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
