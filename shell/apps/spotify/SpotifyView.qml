// Spotify inside the island: switches between the setup, player and browse presentations.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify.player
import qs.apps.spotify.setup
import qs.ui

// Spotify inside the island. Three presentations the pill morphs between:
//
//   setup    no client id, signed out, or waiting on the browser
//   player   now playing with the transport (the resting presentation)
//   browse   search and library, with the player folded into a capsule
//
// The host sizes this item to preferredWidth x preferredHeight (they change
// with the presentation, and the island springs to them) and hides it with
// `shown`. Content is laid out against the preferred size, centered and
// top-anchored, so it holds still while the pill around it moves.
//
// Keys: typing searches; Up/Down/PageUp/PageDown move; Enter plays (Shift or
// Ctrl+Enter queues); Tab switches lists; Right opens an album, artist or
// playlist and Left goes back; Space plays/pauses outside the search field;
// Left/Right (player) or Shift+Left/Right seek 10 s; Ctrl+Left/Right skip;
// Ctrl+Up/Down volume; Ctrl+S shuffle; Ctrl+R repeat; Ctrl+L like;
// Ctrl+Space plays/pauses anywhere; Esc steps back, then closes.
Item {
    id: view

    property bool shown: false
    property bool browsing: false

    readonly property string mode: Spotify.authState !== "ready" ? "setup" : browsing ? "browse" : "player"
    readonly property real preferredWidth: mode === "setup" ? 460 : 580
    readonly property real preferredHeight: mode === "setup" ? setup.implicitHeight
        : mode === "browse" ? browser.implicitHeight + 8 + mini.implicitHeight + 10
        : player.implicitHeight
    readonly property int outerRadius: mode === "browse" ? 30 : mode === "player" ? 32 : 28
    // For the dev harness and tests; hosts don't need it.
    readonly property alias browserView: browser

    signal close

    function openSearch(text) {
        browsing = true;
        browser.setSection("search");
        browser.focusField(text === undefined ? browser.query : text);
    }

    function showSection(name) {
        browsing = true;
        browser.setSection(name);
        content.forceActiveFocus();
    }

    function collapse() {
        browsing = false;
        content.forceActiveFocus();
    }

    function stepBack(inField) {
        if (inField && browser.query !== "") {
            browser.clearField();
            return;
        }
        if (browser.depth > 1) {
            browser.back();
            content.forceActiveFocus();
            return;
        }
        if (browsing) {
            collapse();
            return;
        }
        view.close();
    }

    function handleKey(event, inField) {
        if (mode === "setup")
            return setup.handleKey(event);
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        if ((event.modifiers & Qt.ControlModifier) !== 0)
            return handleCtrlKey(event.key);
        if (event.key === Qt.Key_Escape) {
            stepBack(inField);
            return true;
        }
        if (handleNavKey(event.key, shift))
            return true;
        return !inField && handlePlainKey(event, shift);
    }

    // Ctrl shortcuts work everywhere, the search field included.
    function handleCtrlKey(key) {
        const actions = {
            [Qt.Key_Right]: () => Spotify.next(),
            [Qt.Key_Left]: () => Spotify.previous(),
            [Qt.Key_Up]: () => Spotify.setVolume(Spotify.volume + 5),
            [Qt.Key_Down]: () => Spotify.setVolume(Spotify.volume - 5),
            [Qt.Key_S]: () => Spotify.toggleShuffle(),
            [Qt.Key_R]: () => Spotify.cycleRepeat(),
            [Qt.Key_L]: () => Spotify.toggleLike(),
            [Qt.Key_Space]: () => Spotify.togglePlay(),
            [Qt.Key_F]: () => openSearch(),
            [Qt.Key_N]: () => moveOrBrowse(1),
            [Qt.Key_J]: () => moveOrBrowse(1),
            [Qt.Key_P]: () => moveOrBrowse(-1),
            [Qt.Key_K]: () => moveOrBrowse(-1)
        };
        const action = actions[key];
        if (action) {
            action();
            return true;
        }
        if ((key === Qt.Key_Return || key === Qt.Key_Enter) && browsing) {
            browser.queueSelected();
            return true;
        }
        return false;
    }

    // Keys that move and act, also while the search field has focus.
    function handleNavKey(key, shift) {
        if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            switchList(key === Qt.Key_Backtab, shift);
            return true;
        }
        if (key === Qt.Key_Down || key === Qt.Key_Up) {
            moveOrBrowse(key === Qt.Key_Down ? 1 : -1);
            return true;
        }
        if ((key === Qt.Key_PageDown || key === Qt.Key_PageUp) && browsing) {
            browser.move(key === Qt.Key_PageDown ? 5 : -5);
            return true;
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (!browsing)
                Spotify.togglePlay();
            else if (shift)
                browser.queueSelected();
            else
                browser.activate();
            return true;
        }
        return false;
    }

    // Keys the search field would otherwise take: Space, arrows, Backspace, typing.
    function handlePlainKey(event, shift) {
        const key = event.key;
        if (key === Qt.Key_Space) {
            Spotify.togglePlay();
            return true;
        }
        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            stepSideways(key === Qt.Key_Right, shift);
            return true;
        }
        if (key === Qt.Key_Backspace) {
            if (browsing && browser.depth > 1)
                browser.back();
            else
                openSearch();
            return true;
        }
        if (key === Qt.Key_Slash) {
            openSearch("");
            return true;
        }
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (event.text !== "" && !alt && event.text.charCodeAt(0) >= 32) {
            openSearch(event.text);
            return true;
        }
        return false;
    }

    // Tab opens the library (Backtab: devices), then cycles its lists.
    function switchList(backtab, shift) {
        if (!browsing) {
            browsing = true;
            browser.setSection(backtab ? "devices" : "playlists");
        } else {
            browser.cycleSection(backtab || shift ? -1 : 1);
        }
        content.forceActiveFocus();
    }

    // Left/Right: back and open while browsing, otherwise (or with Shift) seek 10 s.
    function stepSideways(forward, shift) {
        if (browsing && !shift) {
            if (forward)
                browser.open(browser.selected);
            else
                browser.back();
        } else {
            Spotify.seekBy(forward ? 10000 : -10000);
        }
    }

    function moveOrBrowse(delta) {
        if (browsing) {
            browser.move(delta);
        } else {
            browsing = true;
            browser.refreshLive();
            content.forceActiveFocus();
        }
    }

    onShownChanged: {
        if (shown) {
            browsing = false;
            if (browser.depth === 0)
                browser.reset("search");
            content.forceActiveFocus();
        }
    }

    onModeChanged: if (mode === "browse" && browser.depth === 0) browser.reset("search")

    // Polling follows whichever island is showing Spotify.
    Binding {
        target: Spotify
        property: "active"
        value: true
        when: view.shown
        restoreMode: Binding.RestoreValue
    }

    Item {
        id: content

        x: Math.round((view.width - width) / 2)
        width: view.preferredWidth
        height: view.preferredHeight
        focus: true

        Keys.onPressed: event => {
            if (view.handleKey(event, false))
                event.accepted = true;
        }

        SetupCard {
            id: setup

            width: parent.width
            shown: view.shown && view.mode === "setup"
            onClose: view.close()
        }

        NowPlaying {
            id: player

            width: parent.width
            shown: view.shown && view.mode === "player"
            onBrowse: section => view.showSection(section)
        }

        Browser {
            id: browser

            width: parent.width
            shown: view.shown && view.mode === "browse"
            keyHandler: view.handleKey
            onPlayed: view.collapse()
        }

        Reveal {
            shown: view.shown && view.mode === "browse"
            delay: 150
            x: 10
            y: browser.implicitHeight + 8
            width: parent.width - 20
            height: mini.implicitHeight
            fromScale: 0.96
            transformOrigin: Item.Bottom

            MiniPlayer {
                id: mini

                anchors.fill: parent
                onExpand: view.collapse()
            }
        }
    }
}
