// Player volume: a level glyph and the volume scrubber, dimmed when the device can't change it.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Row {
    spacing: 8
    opacity: Spotify.device && Spotify.device.supportsVolume ? 1 : 0.4

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        color: Theme.inkDim
        text: Spotify.volume <= 0 ? Icons.volumeOff : Spotify.volume < 34 ? Icons.volumeLow : Spotify.volume < 67 ? Icons.volumeMedium : Icons.volumeHigh
    }
    Scrubber {
        anchors.verticalCenter: parent.verticalCenter
        width: 78
        live: true
        label: "Spotify volume"
        enabledInput: Spotify.device !== null && Spotify.device.supportsVolume
        value: Spotify.volume / 100
        onMoved: v => Spotify.setVolume(v * 100)
    }
}
