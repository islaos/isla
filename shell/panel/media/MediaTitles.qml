// The track's title (with the like heart) over its artist, in the panel player.
import QtQuick
import qs.services.state
import qs.services.system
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
    Text {
        width: parent.width
        elide: Text.ElideRight
        text: Media.artist
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
