// The heart after the track title: accent when the song is in Liked Songs; toggles the like.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.services.system
import qs.ui

Item {
    id: heart

    width: 15
    height: 19

    Accessible.role: Accessible.Button
    Accessible.name: Media.liked ? qsTrId("panel.likeHeart.removeFromLikedSongs") : qsTrId("panel.likeHeart.saveToLikedSongs")

    Glyph {
        anchors.centerIn: parent
        size: 15
        text: Media.liked ? Icons.heart : Icons.heartOutline
        color: Media.liked ? Theme.accent : heartMouse.containsMouse ? Theme.ink : Theme.inkDim
        scale: pressSpring.value

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        // The press: the mock's spring (0.2 / 0.62), so release overshoots a hair.
        Spring {
            id: pressSpring

            target: heartMouse.pressed && !Theme.reducedMotion ? 0.92 : 1
            response: 0.2
            dampingFraction: 0.62
            epsilon: 0.0005
            value: 1
        }
    }

    MouseArea {
        id: heartMouse

        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.toggleLike()
    }
}
