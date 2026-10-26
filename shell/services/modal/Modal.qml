pragma Singleton

// Whether a modal card is up (a pairing card, the session countdown or a polkit request), which overlays that grab the keyboard (the window switcher, the workspace overview) yield to, and whether such an overlay is still mapped, which the cards wait for.
import QtQuick
import Quickshell
import qs.services.bluetooth
import qs.services.polkit
import qs.services.power

// A pairing card or the session countdown dims the monitor and takes the
// island's focus grab, and a polkit request its own overlay's; an
// overlay's grab would end it, which declines the pairing, cancels the
// countdown or the request. So an overlay neither opens nor
// stays up while a card is (`up`), and a card arriving while an overlay
// is still mapped (fading out) waits for it to go (`overlayMapped`)
// before it takes its grab: Hyprland, unmapping a layer surface that has
// the pointer, focuses a window, which would take the keyboard from the
// card while its grab stays on (Esc would no longer reach it).
Singleton {
    id: root

    readonly property bool up: Pairing.current !== null || Session.action !== "" || Polkit.current !== null
    // The overlay windows mapped now: up or fading out (the overview's
    // surface stays mapped while closed, empty on the background layer,
    // and counts only while it shows or fades).
    property var mapped: []
    // Mapped, or unmapped less than `settle` ago: the compositor handles
    // the unmap (and its refocus) after the requests sent with it, so a
    // grab taken in the same turn would still lose the keyboard.
    readonly property bool overlayMapped: mapped.length > 0 || settle.running

    // Overlay `window` is mapped (`on`), or gone. Mapping tells the
    // islands (`overlayShown`): an island grab turned off now would never
    // be cleared (Quickshell drops a grab it deactivates without
    // `cleared`), so the island closes what held it, as a click outside
    // would.
    function mapOverlay(window, on) {
        const has = mapped.includes(window);
        if (on && !has) {
            mapped = mapped.concat([window]);
            overlayShown();
        } else if (!on && has) {
            mapped = mapped.filter(w => w !== window);
            settle.restart();
        }
    }

    signal overlayShown

    // An island started wanting the keyboard: the overlays (switcher,
    // overview) end, so what a bind opened gets the typing.
    signal islandKeys

    function islandWantsKeys() {
        islandKeys();
    }

    Timer {
        id: settle

        interval: 150
    }
}
