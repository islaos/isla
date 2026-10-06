// What an ear says: the app icon (or a glyph, or a ringing call's green phone) and the sender, bold and elided at 160 px.
import QtQuick
import qs.services.state
import qs.ui

// SPEC 2.5: icon 18, sender 13 bold elided at 160, 8 apart. A ringing call
// shows the mock's 20 px green circle with its glyph.
Row {
    id: row

    required property var entry

    spacing: 8

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: row.entry.ring ? 20 : 18
        height: width

        Rectangle {
            anchors.fill: parent
            visible: row.entry.ring === true
            radius: 10
            color: "#5ccf8f"

            Glyph {
                anchors.centerIn: parent
                size: 12
                color: "#000000"
                text: row.entry.glyph || String.fromCodePoint(0xF03F2)
            }
        }

        Artwork {
            anchors.fill: parent
            visible: !row.entry.ring && (row.entry.icon || "") !== ""
            size: 18
            icon: true
            source: row.entry.icon || ""
            fallback: row.entry.glyph || Theme.glyph.bell
        }

        Glyph {
            anchors.centerIn: parent
            visible: !row.entry.ring && (row.entry.icon || "") === ""
            size: 15
            color: Theme.accent
            text: row.entry.glyph || Theme.glyph.bell
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 160)
        text: row.entry.title || ""
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Text.NativeRendering
    }
}
