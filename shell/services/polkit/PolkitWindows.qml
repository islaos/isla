// The polkit dialog's windows by monitor: the dialog's own (dev frame timing, `polkit@<monitor>`), the island's (for a dialog whose grab lets the island in) and how many dialog windows are mapped now (a grab given back after the dialog waits for them).
import QtQuick

QtObject {
    id: root

    property var overlays: ({})
    property var islands: ({})
    property int mapped: 0

    function mapDialog(on) {
        mapped = Math.max(0, mapped + (on ? 1 : -1));
    }

    function registerIsland(screenName, window) {
        const next = Object.assign({}, islands);
        if (window)
            next[screenName] = window;
        else
            delete next[screenName];
        islands = next;
    }

    function register(screenName, window) {
        overlays = Object.assign({}, overlays, {
            [screenName]: window
        });
    }
}
