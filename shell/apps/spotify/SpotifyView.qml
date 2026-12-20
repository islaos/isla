// Spotify inside the island: the setup, player, browse, lyrics and shortcut presentations, one flying cover, the aura and the key model.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify.devices
import qs.apps.spotify.kit
import qs.apps.spotify.lyrics
import qs.apps.spotify.player
import qs.apps.spotify.setup
import qs.apps.spotify.view
import qs.ui

// Spotify inside the island. The presentations the pill morphs between:
//
//   setup    no client id, signed out, or waiting on the browser (460 wide)
//   player   now playing (580 x 200; 238 with the lyric strip; 212 with
//            nothing playing; + the device drawer while it is open)
//   browse   search and library over the mini player (580 x 458)
//   lyrics   the lyrics over the mini player (580 x 458)
//   keys     the shortcut sheet (580 x its content)
//
// The host sizes this item to preferredWidth x preferredHeight (the island
// springs to them) and hides it with `shown`. Content is laid out against
// the preferred size, centered and top-anchored, so it holds still while
// the pill moves. One cover flies between the presentations' anchors; the
// aura glows behind it; Alt held shows key hints. Keys: view/KeyModel.qml.
// It opens where it was left (view/PlaceKeeper.qml, SpotifyPlace): the
// presentation and the browser's pages, scroll and selection.
Item {
    id: view

    property bool shown: false
    // Shown again without closing (back from under the share picker): it
    // stays where it was instead of opening on the player.
    property bool resumed: false
    // The presentation asked for; setup wins while not signed in.
    property string presentation: "player"
    property bool devicesOpen: false
    property bool showKeys: false

    readonly property string mode: Spotify.authState !== "ready" ? "setup" : presentation
    readonly property real preferredWidth: mode === "setup" ? 460 : 580
    readonly property real preferredHeight: {
        if (mode === "setup")
            return setup.implicitHeight;
        if (mode === "keys")
            return sheet.implicitHeight;
        if (mode === "player")
            return player.implicitHeight + (devicesOpen ? drawer.contentHeight : 0);
        return 458;
    }
    readonly property int outerRadius: mode === "player" ? 32 : mode === "setup" ? 28 : 30
    // For the dev harness and tests; hosts don't need it.
    readonly property alias browserView: browser

    signal close

    function present(name) {
        if (name !== "player")
            devicesOpen = false;
        presentation = name;
        if (name === "browse" && browser.depth === 0)
            browser.reset("home");
        content.forceActiveFocus();
    }

    function openDevices(on) {
        if (on && presentation !== "player")
            present("player");
        devicesOpen = on;
        if (on)
            Spotify.refreshDevices();
    }

    function openSearch(text) {
        present("browse");
        browser.focusField(text === undefined ? browser.query : text);
    }

    function showSection(name) {
        present("browse");
        browser.setSection(name);
        content.forceActiveFocus();
    }

    function collapse() {
        present("player");
    }

    function handleKey(event, inField) {
        return keys.handle(event, inField);
    }

    // The cover opens the album (or the show) from the player, and goes back to the player elsewhere.
    function coverClicked() {
        const t = Spotify.track;
        if (mode !== "player" || !t) {
            present("player");
            return;
        }
        const episode = t.kind === "episode";
        const uri = episode ? t.showUri : t.albumUri;
        if (uri === "")
            return;
        present("browse");
        browser.openPage(episode ? "show" : "album", {
            id: uri.split(":").pop(),
            uri: uri,
            title: t.album,
            image: t.image
        });
    }

    function openArtist() {
        const t = Spotify.track;
        if (!t || t.artistUri === "")
            return;
        present("browse");
        browser.openPage("artist", {
            id: t.artistUri.split(":").pop(),
            uri: t.artistUri,
            title: t.artistNames && t.artistNames.length > 0 ? t.artistNames[0] : t.artists
        });
    }

    // The flying cover's rect in the presentation on screen.
    function coverAnchor() {
        // Nothing playing: the idle state has no cover, as in the mock.
        if (mode === "player")
            return Spotify.track === null && Spotify.stateKnown ? null : { x: 20, y: 18, size: 72, r: 14 };
        if (mode === "lyrics")
            return { x: 20, y: 12, size: 44, r: 9 };
        if (mode === "browse")
            return { x: 18, y: preferredHeight - 62, size: 44, r: 9 };
        return null;
    }

    onShownChanged: {
        showKeys = false;
        if (!shown) {
            place.closed();
            return;
        }
        if (!resumed) {
            devicesOpen = false;
            presentation = place.opened();
        }
        content.forceActiveFocus();
    }
    onPresentationChanged: if (shown)
        place.save()

    PlaceKeeper {
        id: place

        view: view
        browser: browser
    }

    // Polling follows whichever island is showing Spotify.
    ActiveHold {
        when: view.shown
    }

    Connections {
        target: Spotify
        ignoreUnknownSignals: true

        // A play found no device online: show where it could go.
        function onDeviceNeeded() {
            view.openDevices(true);
        }
    }

    KeyModel {
        id: keys

        view: view
        browser: browser
        lyrics: lyricsView
        drawer: drawer
        sheet: sheet
        setup: setup
        player: player
        cover: cover
        home: content
    }

    Item {
        id: content

        x: Math.round((view.width - width) / 2)
        width: view.preferredWidth
        height: view.preferredHeight
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Alt) {
                view.showKeys = true;
                return;
            }
            if (view.handleKey(event, false))
                event.accepted = true;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt)
                view.showKeys = false;
        }
        onActiveFocusChanged: if (!activeFocus && !view.shown)
            view.showKeys = false

        CoverAura {
            anchors.fill: parent
            // Offline the cover loses its color, and so does the glow.
            mode: !view.shown || !Spotify.online ? "off" : view.mode === "player" ? "on" : view.mode === "lyrics" ? "wide" : "off"
        }

        SetupCard {
            id: setup

            width: parent.width
            shown: view.shown && view.mode === "setup"
            onClose: view.close()
        }

        NowPlaying {
            id: player

            width: 580
            shown: view.shown && view.mode === "player"
            showKeys: view.showKeys
            drawerOpen: view.devicesOpen
            onBrowse: section => section === "search" ? view.openSearch("") : view.showSection(section)
            onOpenLyrics: view.present("lyrics")
            onOpenDevices: view.openDevices(!view.devicesOpen)
            onOpenArtist: view.openArtist()
        }

        DeviceDrawer {
            id: drawer

            y: player.implicitHeight
            width: 580
            open: view.devicesOpen && view.mode === "player" && view.shown
            onCloseRequested: view.openDevices(false)
        }

        Browser {
            id: browser

            width: 580
            height: 380
            shown: view.shown && view.mode === "browse"
            keyHandler: view.handleKey
            onPlayed: view.collapse()
        }

        LyricsView {
            id: lyricsView

            width: 580
            height: 388
            shown: view.shown && view.mode === "lyrics"
            onBack: view.present("player")
        }

        ShortcutSheet {
            id: sheet

            width: 580
            shown: view.shown && view.mode === "keys"
            onClose: view.present("player")
        }

        Reveal {
            shown: view.shown && (view.mode === "browse" || view.mode === "lyrics")
            delay: 150
            x: 10
            y: 388
            width: 560
            height: 60
            fromScale: 0.96
            transformOrigin: Item.Bottom

            MiniPlayer {
                anchors.fill: parent
                lyricsMode: view.mode === "lyrics"
                onExpand: view.collapse()
                onToggleLyrics: view.present(view.mode === "lyrics" ? "player" : "lyrics")
            }
        }

        FlyingCover {
            id: cover

            anchors.fill: parent
            // Hidden with the view, so it fades in at its anchor on open.
            anchor: view.shown ? view.coverAnchor() : null
            faded: !Spotify.online && Spotify.stateKnown
            onClicked: view.coverClicked()
        }
    }
}
