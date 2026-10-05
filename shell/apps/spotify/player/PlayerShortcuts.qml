// Player shortcut buttons: search, queue, and the always-play-here toggle.
import QtQuick
import qs.apps.spotify
import qs.ui

Row {
    id: shortcuts

    signal browse(string section)

    spacing: 4

    CircleButton {
        diameter: 34
        quiet: true
        label: "Search Spotify"
        glyph: Icons.search
        onClicked: shortcuts.browse("search")
    }
    CircleButton {
        diameter: 34
        quiet: true
        label: "Queue"
        glyph: Icons.queue
        onClicked: shortcuts.browse("queue")
    }
    CircleButton {
        diameter: 34
        quiet: !Spotify.playHere
        on: Spotify.playHere
        label: Spotify.playHere ? "Always play on " + Spotify.deviceName + " (on)" : "Always play on " + Spotify.deviceName + " (off)"
        glyph: Icons.computer
        onClicked: Spotify.setPlayHere(!Spotify.playHere)
    }
}
