// The lock card's media group: the art, title and artist of what plays, and Previous, Play or Pause and Next.
import QtQuick
import qs.control.parts
import qs.services.lock
import qs.services.state
import qs.ui

// HANDOFF "Slice 14": padding 12, radius 22, `raised`; art 44 radius 10;
// the title `fs(14)` bold over the artist `fs(12)` `inkDim`, 4 apart,
// both eliding; Previous and Next round 32 buttons around Pause, filled
// 40. Title and artist are all of the player the lock shows.
Rectangle {
    id: group

    implicitHeight: 68
    radius: 22
    color: Theme.raised

    Artwork {
        id: art

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        size: 44
        source: LockMedia.art
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: 12
        anchors.right: controls.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: LockMedia.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: LockMedia.artist
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: controls

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        RoundButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.previous
            label: "Previous"
            opacity: LockMedia.canPrevious ? 1 : 0.34
            onClicked: LockMedia.previous()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 40
            glyph: LockMedia.playing ? Theme.glyph.pause : Theme.glyph.play
            label: LockMedia.playing ? "Pause" : "Play"
            onClicked: LockMedia.toggle()
        }
        RoundButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.next
            label: "Next"
            opacity: LockMedia.canNext ? 1 : 0.34
            onClicked: LockMedia.next()
        }
    }
}
