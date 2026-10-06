// Player transport: shuffle, previous, the solid play disc, next and repeat (back 15 and forward 30 for episodes).
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints

// 36, 40, 52, 40, 36 with 12 between. Shuffle and repeat light their glyph
// and a dot when on; the play disc is the one solid control. Episodes swap
// shuffle and repeat for back 15 s and forward 30 s.
Row {
    id: transport

    property bool showKeys: false
    readonly property bool episode: Spotify.isEpisode
    readonly property alias shuffle: shuffleButton
    readonly property alias previous: previousButton
    readonly property alias play: playButton
    readonly property alias next: nextButton
    readonly property alias repeat: repeatButton

    spacing: 12

    KeyButton {
        id: shuffleButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 36
        dim: true
        checkable: !transport.episode
        toggled: !transport.episode && Spotify.shuffle
        label: transport.episode ? "Back 15 seconds" : Spotify.shuffle ? "Shuffle on" : "Shuffle off"
        glyph: transport.episode ? Icons.rewind15 : Icons.shuffle
        keyHint: transport.episode ? "" : "Ctrl S"
        showKeys: transport.showKeys
        onClicked: transport.episode ? Spotify.seekBy(-15000) : Spotify.toggleShuffle()
    }
    KeyButton {
        id: previousButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        glyphSize: 20
        dim: true
        label: "Previous"
        glyph: Icons.previous
        keyHint: "Ctrl \u2190"
        showKeys: transport.showKeys
        onClicked: Spotify.previous()
    }
    KeyButton {
        id: playButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 52
        glyphSize: 24
        solid: true
        // The play triangle's mass sits left of its box.
        glyphOffset: Spotify.isPlaying ? 0 : 2
        label: Spotify.isPlaying ? "Pause" : "Play"
        glyph: Spotify.isPlaying ? Icons.pause : Icons.play
        keyHint: "Space"
        showKeys: transport.showKeys
        onClicked: Spotify.togglePlay()
    }
    KeyButton {
        id: nextButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        glyphSize: 20
        dim: true
        label: "Next"
        glyph: Icons.next
        keyHint: "Ctrl \u2192"
        showKeys: transport.showKeys
        onClicked: Spotify.next()
    }
    KeyButton {
        id: repeatButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 36
        dim: true
        toggled: !transport.episode && Spotify.repeat !== "off"
        label: transport.episode ? "Forward 30 seconds" : Spotify.repeat === "track" ? "Repeat this song" : Spotify.repeat === "context" ? "Repeat on" : "Repeat off"
        glyph: transport.episode ? Icons.forward30 : Spotify.repeat === "track" ? Icons.repeatOnce : Icons.repeat
        keyHint: transport.episode ? "" : "Ctrl R"
        showKeys: transport.showKeys
        onClicked: transport.episode ? Spotify.seekBy(30000) : Spotify.cycleRepeat()
    }
}
