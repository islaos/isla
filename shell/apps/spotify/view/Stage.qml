// The presentations of the Spotify view laid out together: setup, player, device drawer, browser, lyrics, shortcuts, the mini player and the flying cover.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse
import qs.apps.spotify.devices
import qs.apps.spotify.kit
import qs.apps.spotify.lyrics
import qs.apps.spotify.player
import qs.apps.spotify.setup
import qs.ui
import qs.apps.spotify.view.keys

// Each presentation shows itself from the view's `mode` (SpotifyView) and
// sends its requests back to it; the view reaches them by the aliases.
Item {
    id: stage

    // The SpotifyView.
    required property var owner

    readonly property alias setup: setup
    readonly property alias player: player
    readonly property alias drawer: drawer
    readonly property alias browser: browser
    readonly property alias lyricsView: lyricsView
    readonly property alias sheet: sheet
    readonly property alias cover: cover

    focus: true

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Alt) {
            stage.owner.showKeys = true;
            return;
        }
        if (stage.owner.handleKey(event, false))
            event.accepted = true;
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Alt)
            stage.owner.showKeys = false;
    }
    onActiveFocusChanged: if (!activeFocus && !stage.owner.shown)
        stage.owner.showKeys = false

    CoverAura {
        anchors.fill: parent
        // Offline the cover loses its color, and so does the glow.
        mode: !stage.owner.shown || !Spotify.online ? "off" : stage.owner.mode === "player" ? "on" : stage.owner.mode === "lyrics" ? "wide" : "off"
    }

    SetupCard {
        id: setup

        width: parent.width
        shown: stage.owner.shown && stage.owner.mode === "setup"
        onClose: stage.owner.close()
    }

    NowPlaying {
        id: player

        width: 580
        shown: stage.owner.shown && stage.owner.mode === "player"
        showKeys: stage.owner.showKeys
        drawerOpen: stage.owner.devicesOpen
        onBrowse: section => section === "search" ? stage.owner.openSearch("") : stage.owner.showSection(section)
        onOpenLyrics: stage.owner.present("lyrics")
        onOpenDevices: stage.owner.openDevices(!stage.owner.devicesOpen)
        onOpenArtist: stage.owner.openArtist()
    }

    DeviceDrawer {
        id: drawer

        y: player.implicitHeight
        width: 580
        open: stage.owner.devicesOpen && stage.owner.mode === "player" && stage.owner.shown
        onCloseRequested: stage.owner.openDevices(false)
    }

    Browser {
        id: browser

        width: 580
        height: 380
        shown: stage.owner.shown && stage.owner.mode === "browse"
        keyHandler: stage.owner.handleKey
        onPlayed: stage.owner.collapse()
    }

    LyricsView {
        id: lyricsView

        width: 580
        height: 388
        shown: stage.owner.shown && stage.owner.mode === "lyrics"
        onBack: stage.owner.present("player")
    }

    ShortcutSheet {
        id: sheet

        width: 580
        shown: stage.owner.shown && stage.owner.mode === "keys"
        onClose: stage.owner.present("player")
    }

    Reveal {
        shown: stage.owner.shown && (stage.owner.mode === "browse" || stage.owner.mode === "lyrics")
        delay: 150
        x: 10
        y: 388
        width: 560
        height: 60
        fromScale: 0.96
        transformOrigin: Item.Bottom

        MiniPlayer {
            anchors.fill: parent
            lyricsMode: stage.owner.mode === "lyrics"
            onExpand: stage.owner.collapse()
            onToggleLyrics: stage.owner.present(stage.owner.mode === "lyrics" ? "player" : "lyrics")
        }
    }

    FlyingCover {
        id: cover

        anchors.fill: parent
        // Hidden with the view, so it fades in at its anchor on open.
        anchor: stage.owner.shown ? stage.owner.coverAnchor() : null
        faded: !Spotify.online && Spotify.stateKnown
        onClicked: stage.owner.coverClicked()
    }
}
