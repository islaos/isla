// The lock card's media group: the art, title and artist of what plays, unless they are hidden, and Previous, Play or Pause and Next.
import QtQuick
import qs.control.parts
import qs.services.lock
import qs.services.state
import qs.ui

// HANDOFF "Slice 14": padding 12, radius 22, `raised`; art 44 radius 10;
// the title `fs(14)` bold over the artist `fs(12)` `inkDim`, 4 apart,
// both eliding; Previous and Next round 32 buttons around Pause, filled
// 40. Title and artist are all of the player the lock shows; hidden
// (LockMedia.named), the buttons stand alone in the middle.
Rectangle {
    id: group

    implicitHeight: 68
    radius: 22
    color: Theme.raised

    Artwork {
        id: art

        x: 12
        visible: LockMedia.named
        anchors.verticalCenter: parent.verticalCenter
        size: 44
        source: LockMedia.art
    }

    Column {
        visible: LockMedia.named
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

        x: LockMedia.named ? parent.width - width - 12 : Math.round((parent.width - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        RoundButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.previous
            label: qsTrId("lock.mediaGroup.previous")
            opacity: LockMedia.canPrevious ? 1 : 0.34
            onClicked: LockMedia.previous()
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 40
            glyph: LockMedia.playing ? Theme.glyph.pause : Theme.glyph.play
            label: LockMedia.playing ? qsTrId("lock.mediaGroup.pause") : qsTrId("lock.mediaGroup.play")
            onClicked: LockMedia.toggle()
        }
        RoundButton {
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.next
            label: qsTrId("lock.mediaGroup.next")
            opacity: LockMedia.canNext ? 1 : 0.34
            onClicked: LockMedia.next()
        }
    }
}
