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
import qs.apps.spotify.view.keys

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
            return content.setup.implicitHeight;
        if (mode === "keys")
            return content.sheet.implicitHeight;
        if (mode === "player")
            return content.player.implicitHeight + (devicesOpen ? content.drawer.contentHeight : 0);
        return 458;
    }
    readonly property int outerRadius: mode === "player" ? 32 : mode === "setup" ? 28 : 30
    // For the dev harness and tests; hosts don't need it.
    readonly property var browserView: content.browser

    signal close

    function present(name) {
        if (name !== "player")
            devicesOpen = false;
        presentation = name;
        if (name === "browse" && content.browser.depth === 0)
            content.browser.reset("home");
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
        content.browser.focusField(text === undefined ? content.browser.query : text);
    }

    function showSection(name) {
        present("browse");
        content.browser.setSection(name);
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
        covers.clicked();
    }
    function openArtist() {
        covers.openArtist();
    }
    // The flying cover's rect in the presentation on screen.
    function coverAnchor() {
        return covers.anchor();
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

    CoverNav {
        id: covers

        owner: view
    }

    PlaceKeeper {
        id: place

        view: view
        browser: content.browser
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
        browser: content.browser
        lyrics: content.lyricsView
        drawer: content.drawer
        sheet: content.sheet
        setup: content.setup
        player: content.player
        cover: content.cover
        home: content
    }

    Stage {
        id: content

        owner: view
        x: Math.round((view.width - width) / 2)
        width: view.preferredWidth
        height: view.preferredHeight
    }
}
