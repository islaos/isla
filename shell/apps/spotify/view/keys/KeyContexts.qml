// Spotify keys by context: browsing (move, open, play, queue), the player (seek, play) and plain typing that searches.
import QtQuick
import qs.apps.spotify

QtObject {
    required property var model

    function browseKey(event, inField) {
        const key = event.key;
        if (key === Qt.Key_Down || key === Qt.Key_Up) {
            model.browser.move(key === Qt.Key_Down ? 1 : -1);
            return true;
        }
        if (key === Qt.Key_PageDown || key === Qt.Key_PageUp) {
            model.browser.move(key === Qt.Key_PageDown ? 5 : -5);
            return true;
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            if (event.modifiers & Qt.ShiftModifier)
                model.browser.queueSelected();
            else
                model.browser.activate();
            return true;
        }
        if (inField)
            return false;
        if (key === Qt.Key_Right) {
            model.browser.open(model.browser.selected);
            return true;
        }
        if ((key === Qt.Key_Left || key === Qt.Key_Backspace) && model.browser.depth > 1) {
            model.browser.back();
            return true;
        }
        return false;
    }

    function playerKey(event) {
        const key = event.key;
        if (key === Qt.Key_Down || key === Qt.Key_Up) {
            model.view.showSection("home");
            return true;
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            Spotify.togglePlay();
            return true;
        }
        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            Spotify.seekBy(key === Qt.Key_Right ? 10000 : -10000);
            return true;
        }
        return false;
    }

    // Keys the search field would otherwise take.
    function plainKey(event) {
        if (event.key === Qt.Key_Space) {
            Spotify.togglePlay();
            return true;
        }
        if (event.key === Qt.Key_Slash) {
            model.view.openSearch("");
            return true;
        }
        if (event.text === "?") {
            model.view.present(model.mode === "keys" ? "player" : "keys");
            return true;
        }
        if (event.key === Qt.Key_Backspace) {
            model.view.openSearch();
            return true;
        }
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (event.text !== "" && !alt && event.text.charCodeAt(0) >= 32) {
            model.view.openSearch(model.browser.query + event.text);
            return true;
        }
        return false;
    }
}
