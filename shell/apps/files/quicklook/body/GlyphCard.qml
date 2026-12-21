// Quick Look's body for a file without a preview: its picture large, its name, meta and a note.
import QtQuick
import qs.apps.files.widgets
import qs.services.state

Item {
    id: glyphCard

    property var file: null
    property string meta
    property string note
    // Glyph only: no thumbnail, so nothing is decoded in the shell.
    property bool glyphOnly: false

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 420)
        spacing: 10

        FileThumb {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 150
            height: 150
            radius: 22
            entry: glyphCard.file
            // Drive files get no thumbnails.
            glyphOnly: glyphCard.glyphOnly || glyphCard.file !== null && String(glyphCard.file.path).startsWith("drive:")
            size: "x-large"
        }

        Item {
            width: 1
            height: 4
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: glyphCard.file ? glyphCard.file.name : ""
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(17)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: glyphCard.meta
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: glyphCard.note !== ""
            text: glyphCard.note
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
