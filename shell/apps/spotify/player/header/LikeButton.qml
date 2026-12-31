// The 28 px like toggle after the player title: heart for songs, bookmark for episodes, with a pop and a ring on save.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.services.state

// Saving pops the glyph (0.6 to 1.28 to 1, 420 ms) and opens an accent
// ring (0.6 to 1.5 while fading). Only a save from here (click, Ctrl+L
// through toggle()) pops; reduced motion skips it.
KeyButton {
    id: like

    readonly property bool episode: Spotify.isEpisode

    diameter: 28
    glyphSize: 16
    dim: true
    lit: Spotify.liked
    checkable: true
    label: episode ? (Spotify.liked ? qsTrId("spotify.likeButton.removeFromYourEpisodes") : qsTrId("spotify.likeButton.saveEpisode")) : (Spotify.liked ? qsTrId("spotify.likeButton.removeFromLikedSongs") : qsTrId("spotify.likeButton.saveToLikedSongs"))
    glyph: episode ? (Spotify.liked ? Icons.bookmark : Icons.bookmarkOutline) : (Spotify.liked ? Icons.heart : Icons.heartOutline)
    keyHint: "Ctrl L" // i18n: not text
    hintSide: "right"
    Accessible.checked: Spotify.liked
    onClicked: toggle()

    function toggle() {
        if (!Spotify.liked && Spotify.track && !Theme.reducedMotion)
            pop.restart();
        Spotify.toggleLike();
    }

    Rectangle {
        id: ring

        anchors.fill: parent
        anchors.margins: 2
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        opacity: 0
    }

    ParallelAnimation {
        id: pop

        SequentialAnimation {
            NumberAnimation {
                target: like
                property: "glyphScale"
                from: 0.6
                to: 1.28
                duration: 230
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: like
                property: "glyphScale"
                to: 1
                duration: 190
                easing.type: Easing.OutBack
            }
        }
        NumberAnimation {
            target: ring
            property: "scale"
            from: 0.6
            to: 1.5
            duration: 420
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: ring
            property: "opacity"
            from: 1
            to: 0
            duration: 420
            easing.type: Easing.OutCubic
        }
    }
}
