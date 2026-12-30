// Keeps a Spotify view's place in SpotifyPlace: saves it as it moves and when the view closes, puts it back when the view opens.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse
import qs.apps.spotify.service.place

// The view calls opened() when it shows (not when it resumes) and closed()
// when it hides; the browser's placeMoved and every presentation change
// save while it is on screen. Saves go to SpotifyPlace with this view as
// the saver, so another monitor's view puts the place back on its next
// open while this one keeps its live pages.
QtObject {
    id: keeper

    required property SpotifyView view
    required property Browser browser
    // SpotifyPlace.serial as of this view's last save or restore.
    property int serial: 0

    readonly property var lasting: ["player", "browse", "lyrics"]

    function presentationOf(name) {
        return lasting.indexOf(name) >= 0 ? name : "player"; // i18n: not text
    }

    function save() {
        if (Spotify.authState !== "ready")
            return;
        serial = SpotifyPlace.save({
            presentation: presentationOf(view.presentation),
            browse: browser.depth > 0 ? browser.place() : null
        });
    }

    // The presentation to open on: a deep link's, else the saved one (its
    // browser place put back first when another view saved it), else the
    // one this view was left on. Signed out nothing is put back and the
    // place waits (serial untouched) for the first open after sign-in.
    function opened() {
        const target = SpotifyPlace.takeTarget();
        const saved = SpotifyPlace.place;
        let presentation = presentationOf(view.presentation);
        if (Spotify.authState === "ready" && saved && SpotifyPlace.serial !== serial) {
            serial = SpotifyPlace.serial;
            if (saved.browse)
                browser.restorePlace(saved.browse);
            presentation = presentationOf(saved.presentation);
        }
        if (browser.depth === 0)
            browser.reset("home");
        return target !== "" ? target : presentation;
    }

    function closed() {
        save();
    }

    readonly property Connections _moves: Connections {
        target: keeper.browser

        function onPlaceMoved() {
            if (keeper.view.shown)
                keeper.save();
        }
    }
}
