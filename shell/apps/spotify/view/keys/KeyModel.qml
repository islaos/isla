// Spotify's one keyboard model: routes keys to the presentation on screen, then the player and library shortcuts.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse
import qs.apps.spotify.devices
import qs.apps.spotify.lyrics
import qs.apps.spotify.player
import qs.apps.spotify.setup

// Keys go first to whatever is on screen: setup, the shortcut sheet, the
// lyrics view (outside the search field), the device drawer while open,
// the browser while browsing. Then:
//   Ctrl: Left/Right skip, Up/Down volume, S shuffle, R repeat, L like,
//         Space play/pause, F search, Y lyrics, D devices, M mute,
//         N/J and P/K move (or open Home), Enter queues while browsing,
//         Tab / Shift+Tab walk the focus over the player's controls.
//   Esc steps back (focus ring, drawer, field, page, presentation), then closes.
//   Tab opens Home, then cycles the lists. Browsing: Up/Down, PageUp/Down
//   move, Enter plays (Shift queues), Right opens, Left/Backspace go back.
//   Player: Up/Down open Home, Enter/Space play/pause, Left/Right seek 10 s.
//   Outside the field: Space play/pause, / search, ? shortcut sheet, and
//   typing searches.
QtObject {
    id: model

    required property SpotifyView view
    required property Browser browser
    required property LyricsView lyrics
    required property DeviceDrawer drawer
    required property ShortcutSheet sheet
    required property SetupCard setup
    required property NowPlaying player
    required property Item cover
    required property Item home

    readonly property string mode: view.mode

    function handle(event, inField) {
        if (mode === "setup")
            return setup.handleKey(event);
        if (routed(event, inField))
            return true;
        if ((event.modifiers & Qt.ControlModifier) !== 0)
            return ctrlKey(event);
        if (event.key === Qt.Key_Escape) {
            stepBack(inField);
            return true;
        }
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            if (mode === "browse")
                browser.cycleSection(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            else
                view.showSection("home");
            return true;
        }
        if (mode === "browse" ? contexts.browseKey(event, inField) : contexts.playerKey(event))
            return true;
        return !inField && contexts.plainKey(event);
    }

    // The presentation on screen gets the keys first.
    function routed(event, inField) {
        if (mode === "keys" && sheet.handleKey(event))
            return true;
        if (mode === "lyrics" && !inField && lyrics.handleKey(event, inField))
            return true;
        if (view.devicesOpen && drawer.handleKey(event))
            return true;
        return mode === "browse" && browser.handleKey(event, inField);
    }

    function ctrlKey(event) {
        const actions = {
            [Qt.Key_Right]: () => Spotify.next(),
            [Qt.Key_Left]: () => Spotify.previous(),
            [Qt.Key_Up]: () => Spotify.setVolume(Spotify.volume + 5),
            [Qt.Key_Down]: () => Spotify.setVolume(Spotify.volume - 5),
            [Qt.Key_S]: () => Spotify.toggleShuffle(),
            [Qt.Key_R]: () => Spotify.cycleRepeat(),
            [Qt.Key_L]: () => model.player.header.like.toggle(),
            [Qt.Key_Space]: () => Spotify.togglePlay(),
            [Qt.Key_F]: () => model.view.openSearch(),
            [Qt.Key_Y]: () => model.view.present(model.mode === "lyrics" ? "player" : "lyrics"),
            [Qt.Key_D]: () => model.view.openDevices(!model.view.devicesOpen),
            [Qt.Key_M]: () => Spotify.toggleMute(),
            [Qt.Key_N]: () => model.moveOrBrowse(1),
            [Qt.Key_J]: () => model.moveOrBrowse(1),
            [Qt.Key_P]: () => model.moveOrBrowse(-1),
            [Qt.Key_K]: () => model.moveOrBrowse(-1),
            [Qt.Key_Tab]: () => model.walker.walk(1),
            [Qt.Key_Backtab]: () => model.walker.walk(-1)
        };
        const action = actions[event.key];
        if (action) {
            action();
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && mode === "browse") {
            browser.queueSelected();
            return true;
        }
        return false;
    }

    function moveOrBrowse(delta) {
        if (mode === "browse")
            browser.move(delta);
        else
            view.showSection("home");
    }

    function stepBack(inField) {
        if (walker.clearFocus())
            return;
        if (view.devicesOpen) {
            view.openDevices(false);
            return;
        }
        if (mode === "browse") {
            if (inField && browser.query !== "")
                browser.clearField();
            else if (browser.depth > 1)
                browser.back();
            else
                view.present("player");
            return;
        }
        if (mode === "lyrics" || mode === "keys") {
            view.present("player");
            return;
        }
        view.close();
    }

    readonly property KeyContexts contexts: KeyContexts {
        model: model
    }
    readonly property KeyFocusWalk walker: KeyFocusWalk {
        model: model
    }
}
