pragma Singleton

// Who dims which monitor: the ScrimHolds that are on, newest last, which the scrim layer (shell/scrim) shows and sends clicks to.
import QtQuick
import Quickshell

// A card or overlay outside the island's own surface (the Bluetooth pairing
// card, the window switcher) dims its monitor through a ScrimHold of its
// own. The scrim surface of a monitor (shell/scrim/Scrim.qml) is up while
// any hold is on for it, and a click on it goes to the newest one.
Singleton {
    id: root

    property var holds: []
    // A hold that does not catch clicks answers them through a focus grab
    // of its own (the window switcher), which any click outside its window
    // ends, on every monitor. While one is on, no scrim answers a click
    // itself, so one click never answers two holders: it ends the grab,
    // and the next one reaches the hold under it.
    readonly property bool grabbed: holds.some(h => !h.catches)

    function hold(h) {
        if (!holds.includes(h))
            holds = holds.concat([h]);
    }

    function release(h) {
        if (holds.includes(h))
            holds = holds.filter(x => x !== h);
    }

    // The newest hold on monitor `screen`, or null.
    function on(screen) {
        for (let i = holds.length - 1; i >= 0; i--) {
            if (holds[i].screen === screen)
                return holds[i];
        }
        return null;
    }
}
