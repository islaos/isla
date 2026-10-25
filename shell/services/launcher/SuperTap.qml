pragma Singleton

// Super's taps (the `superTap` IPC): one toggles the launcher at once, a second soon after turns the launcher it opened into the panel.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.state

// The single tap is never held back to wait for a second one: it toggles
// the launcher at once, and a second tap within `doubleTap` of a tap that
// opened it, with nothing typed in between, opens the panel in its place:
// the launcher closes and the panel opens in the same turn, so the island
// moves from one view to the other. The launcher is closed here, not by
// Decks.toggleHome, which only closes what the focused monitor shows: focus
// may have crossed to another monitor between the taps. Taps right after a
// double tap do nothing, so a triple tap leaves the panel up. A Super+key
// chord never reaches here: Hyprland drops the Super_L release bind after
// another key.
Singleton {
    id: root

    // The longest gap, in ms, between two taps that make a double tap. In
    // the sandbox two `qs ipc call` processes land as far apart as the taps
    // that started them, within 6 ms (taps 23, 121, 171 and 223 ms apart
    // landed 16 to 23, 120 to 125, 165 to 175 and 219 to 224 ms apart;
    // each call takes about 47 ms), so the window is the hand's: a quick
    // double tap is 120 to 250 ms, and 300 leaves room without catching
    // two deliberate single taps.
    readonly property int doubleTap: 300

    // Date.now() of the last tap; whether it opened the launcher (and
    // nothing has been typed since); whether it was a double tap's second.
    property real last: 0
    property bool opened: false
    property bool doubled: false

    function tap() {
        const now = Date.now();
        const quick = now - last < doubleTap;
        last = now;
        if (quick && opened && IslaState.launcherOpen) {
            opened = false;
            doubled = true;
            IslaState.closeLauncher();
            Decks.toggleHome();
        } else if (!(quick && doubled)) {
            doubled = false;
            IslaState.toggleLauncher();
            opened = IslaState.launcherOpen;
        }
    }

    // Something was typed in the launcher: the next tap is a single one.
    function typed() {
        opened = false;
    }
}
