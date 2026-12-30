// The track's title (with the like heart) over its artist and how many other things play, in the panel player.
import QtQuick
import qs.services.state
import qs.services.system
import qs.services.system.media.sources
import qs.ui

Column {
    spacing: 2

    Row {
        width: parent.width
        height: 19
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - (like.visible ? like.width + parent.spacing : 0))
            elide: Text.ElideRight
            text: Media.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        LikeHeart {
            id: like

            // The heart's ink sits low in its em box in the mock.
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 2
            visible: Media.canLike
        }
    }
    Row {
        width: parent.width
        spacing: 6

        Text {
            width: Math.min(implicitWidth, parent.width - (more.visible ? more.width + parent.spacing : 0))
            elide: Text.ElideRight
            text: Media.artist
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        // Something else plays too; a click on the widget lists it all.
        Text {
            id: more

            visible: MediaSources.several
            text: "+" + (MediaSources.playing.length - 1)
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
