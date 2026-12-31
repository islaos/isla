// Player shortcut buttons at the left of the transport: search, queue and lyrics.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints

// Three quiet 36 px buttons, 2 apart. Lyrics hides for episodes and goes
// faint when the song has none.
Row {
    id: shortcuts

    property bool showKeys: false
    readonly property alias search: searchButton
    readonly property alias queue: queueButton
    readonly property alias lyrics: lyricsButton
    readonly property string lyricsState: Spotify.lyrics ? Spotify.lyrics.state : "none"
    readonly property bool lyricsMissing: Spotify.track === null || lyricsState === "missing" || lyricsState === "instrumental" || lyricsState === "unavailable"

    signal browse(string section)
    signal openLyrics

    spacing: 2

    KeyButton {
        id: searchButton

        diameter: 36
        dim: true
        label: qsTrId("spotify.playerShortcuts.search")
        glyph: Icons.search
        keyHint: "/"
        showKeys: shortcuts.showKeys
        onClicked: shortcuts.browse("search")
    }
    KeyButton {
        id: queueButton

        diameter: 36
        dim: true
        label: qsTrId("spotify.playerShortcuts.queue")
        glyph: Icons.queue
        keyHint: "Tab" // i18n: not text
        showKeys: shortcuts.showKeys
        onClicked: shortcuts.browse("queue")
    }
    KeyButton {
        id: lyricsButton

        visible: !Spotify.isEpisode
        diameter: 36
        dim: true
        faint: shortcuts.lyricsMissing
        label: qsTrId("spotify.playerShortcuts.lyrics")
        glyph: Icons.microphone
        keyHint: "Ctrl Y" // i18n: not text
        showKeys: shortcuts.showKeys
        onClicked: shortcuts.openLyrics()
    }
}
