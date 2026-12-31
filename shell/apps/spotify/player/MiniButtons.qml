// The buttons of the mini player: lyrics, previous, the solid play disc and next.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.apps.spotify.view.hints

Row {
    id: buttons

    property bool lyricsMode: false

    signal toggleLyrics

    anchors.right: parent.right
    anchors.rightMargin: 11
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2

    KeyButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: !Spotify.isEpisode
        diameter: 32
        dim: true
        toggled: buttons.lyricsMode
        label: qsTr("Lyrics")
        glyph: Icons.microphone
        onClicked: buttons.toggleLyrics()
    }
    KeyButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        glyphSize: 17
        dim: true
        label: qsTr("Previous")
        glyph: Icons.previous
        onClicked: Spotify.previous()
    }
    KeyButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 38
        glyphSize: 18
        solid: true
        glyphOffset: Spotify.isPlaying ? 0 : 2
        label: Spotify.isPlaying ? qsTr("Pause") : qsTr("Play")
        glyph: Spotify.isPlaying ? Icons.pause : Icons.play
        onClicked: Spotify.togglePlay()
    }
    KeyButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        glyphSize: 17
        dim: true
        label: qsTr("Next")
        glyph: Icons.next
        onClicked: Spotify.next()
    }
}
