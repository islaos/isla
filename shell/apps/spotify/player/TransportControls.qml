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
        label: transport.episode ? qsTr("Back 15 seconds") : Spotify.shuffle ? qsTr("Shuffle on") : qsTr("Shuffle off")
        glyph: transport.episode ? Icons.rewind15 : Icons.shuffle
        keyHint: transport.episode ? "" : "Ctrl S" // i18n: not text
        showKeys: transport.showKeys
        onClicked: transport.episode ? Spotify.seekBy(-15000) : Spotify.toggleShuffle()
    }
    KeyButton {
        id: previousButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        glyphSize: 20
        dim: true
        label: qsTr("Previous")
        glyph: Icons.previous
        keyHint: "Ctrl \u2190" // i18n: not text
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
        label: Spotify.isPlaying ? qsTr("Pause") : qsTr("Play")
        glyph: Spotify.isPlaying ? Icons.pause : Icons.play
        keyHint: "Space" // i18n: not text
        showKeys: transport.showKeys
        onClicked: Spotify.togglePlay()
    }
    KeyButton {
        id: nextButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        glyphSize: 20
        dim: true
        label: qsTr("Next")
        glyph: Icons.next
        keyHint: "Ctrl \u2192" // i18n: not text
        showKeys: transport.showKeys
        onClicked: Spotify.next()
    }
    KeyButton {
        id: repeatButton

        anchors.verticalCenter: parent.verticalCenter
        diameter: 36
        dim: true
        toggled: !transport.episode && Spotify.repeat !== "off"
        label: transport.episode ? qsTr("Forward 30 seconds") : Spotify.repeat === "track" ? qsTr("Repeat this song") : Spotify.repeat === "context" ? qsTr("Repeat on") : qsTr("Repeat off")
        glyph: transport.episode ? Icons.forward30 : Spotify.repeat === "track" ? Icons.repeatOnce : Icons.repeat
        keyHint: transport.episode ? "" : "Ctrl R" // i18n: not text
        showKeys: transport.showKeys
        onClicked: transport.episode ? Spotify.seekBy(30000) : Spotify.cycleRepeat()
    }
}
