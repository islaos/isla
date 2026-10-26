// A subscribed Workshop item Isla does not play, in the picker's grid: the raised box with the kind's glyph, what it is and why, and its title at the foot; never pickable.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import "../../services/workshop/words.js" as Words

// review/animated-wallpaper/ui-2: a video tile's failed face (radius 14,
// the glyph 20 dim, a 12 bold title and an 11 dim line in the middle, the
// name 12 bold in faint ink at the foot), for a scene, a web wallpaper, a
// program, or an item whose project.json or video isla-system refused.
// No hover ring, no pointer: nothing to pick. The title is the author's:
// plain text.
Rectangle {
    id: tile

    // {title, reason} from WorkshopSource.
    required property var item
    property bool focused: false
    readonly property var why: Words.reason(item.reason)

    radius: 14
    color: Theme.raised

    Accessible.role: Accessible.StaticText
    Accessible.name: item.title + ", " + why[0] + ", " + why[1]

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        // Centred in the room above the name at its foot.
        anchors.verticalCenterOffset: -12
        width: parent.width - 24
        spacing: 2

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 20
            color: Theme.inkDim
            text: Theme.glyph[Words.glyph(tile.item.reason)]
        }
        TileText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: tile.why[0]
            color: Theme.ink
        }
        TileText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: tile.why[1]
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Normal
            color: Theme.inkDim
        }
    }

    TileText {
        x: 12
        width: parent.width - 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        text: tile.item.title
        color: Theme.inkFaint
    }

    Ring {
        shown: tile.focused
        cornerRadius: 14
    }

    component TileText: Text {
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        renderType: Theme.textRendering
    }
}
