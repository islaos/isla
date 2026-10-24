pragma Singleton

// The window switcher's state: Alt+Tab arms it, Tab and Shift+Tab step through the windows by recency, and Alt's release, Esc, a click or the timeout end it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.bluetooth
import qs.services.polkit
import qs.services.power
import qs.services.state
import qs.services.system
import "switcher.js" as Order

// Hyprland drives it (modules/hyprland.conf): Alt+Tab emits the custom
// event "isla-switcher next" (Shift+Tab "prev"), and a release bind on
// Alt_L emits "commit". Events on Hyprland's socket arrive in order and
// need no process per key, so a quick Alt+Tab tap cannot commit before it
// armed. The IPC target isla-switcher (SwitcherIpc) calls the same.
//
// Armed, it lists the windows by recency (WindowHistory) and selects the
// one before the focused window; it shows only after `showDelay`, so a
// quick tap switches without the overlay flashing up. Every way out drops
// the overlay's keyboard: Alt's release, Esc, a click on a window or on
// the scrim, the overlay losing the keyboard, and `timeout` with no step.
// Hyprland refuses to focus a window while an exclusive layer holds the
// keyboard, so a switch waits until the overlay lets it go (`holdsKeys`),
// or `settle` at most.
Singleton {
    id: root

    property bool armed: false
    property bool shown: false
    // The monitor the overlay shows on: the focused one when armed.
    property string screen: ""
    // HyprlandToplevels, most recent first, taken when armed; closed ones
    // drop out while it runs. Plain values, never bindings: a window
    // moving workspace (a minimized one restored as the overlay fades)
    // rebuilds nothing. Both are cleared once the overlay has hidden.
    property var windows: []
    property var groups: []
    property int selected: 0
    readonly property var current: selected >= 0 && selected < windows.length ? windows[selected] : null
    // The overlay holds the keyboard (SwitcherKeys), and the window a
    // switch focuses once it lets go.
    property bool holdsKeys: false
    property var pending: null

    // The overlay's QQuickWindow by monitor, for the dev frame timing
    // (isladevframes).
    property var overlays: ({})

    readonly property int showDelay: 120
    readonly property int timeout: 10000

    function start() {
        WindowHistory.start();
        Windows.start();
    }

    function register(screenName, window) {
        overlays = Object.assign({}, overlays, {
            [screenName]: window
        });
    }

    // Tab (+1) or Shift+Tab (-1): arms the switcher, or steps it.
    function step(delta) {
        if (!armed) {
            arm(delta);
            return;
        }
        const n = windows.length;
        if (n > 0)
            selected = (selected + delta + n) % n;
        idle.restart();
    }

    // A pairing card or the session countdown is modal (it dims the
    // monitor and may hold the island's focus grab, which the switcher's
    // own grab would end, and that declines the pairing or cancels the
    // countdown), and so is a polkit request: the switcher neither arms
    // nor shows while one is up, and one arriving ends it (below).
    function blocked() {
        return Pairing.current !== null || Session.action !== "" || Polkit.current !== null;
    }

    function arm(delta) {
        if (blocked())
            return;
        const list = Order.tabOrder(WindowHistory.sorted(Hyprland.toplevels.values.filter(Order.switchable)));
        if (list.length === 0)
            return;
        windows = list;
        groups = Order.groups(list);
        selected = Order.firstPick(list, Hyprland.activeToplevel, delta);
        screen = IslaState.targetScreen("");
        armed = true;
        reveal.restart();
        idle.restart();
    }

    // Focuses the selected window (Alt released, Enter).
    function commit() {
        pick(current);
    }

    // Focuses `toplevel` (a click on its thumbnail).
    function pick(toplevel) {
        if (!armed)
            return;
        end();
        pending = toplevel;
        if (holdsKeys)
            settle.restart();
        else
            flush();
    }

    function cancel() {
        if (armed)
            end();
    }

    function end() {
        const wasShown = shown;
        armed = false;
        shown = false;
        reveal.stop();
        idle.stop();
        if (!wasShown)
            clear();
    }

    // The overlay finished hiding (SwitcherWindow): the list goes.
    function hidden() {
        if (!armed)
            clear();
    }

    function clear() {
        windows = [];
        groups = [];
        selected = 0;
    }

    // The switch waiting for the overlay to let go of the keyboard.
    function flush() {
        settle.stop();
        const t = pending;
        pending = null;
        if (t)
            Windows.focus(t);
    }

    onHoldsKeysChanged: if (!holdsKeys && pending !== null)
        flush()

    // A window closed while armed: it leaves the list, the selection stays
    // on the same window when it can.
    function prune() {
        const live = Hyprland.toplevels.values;
        const keep = windows.filter(t => t && live.includes(t));
        if (keep.length === windows.length)
            return;
        const was = current;
        windows = keep;
        groups = Order.groups(keep);
        const i = keep.indexOf(was);
        selected = i >= 0 ? i : Math.min(selected, keep.length - 1);
        if (keep.length === 0)
            cancel();
    }

    function command(name) {
        if (name === "next")
            step(1);
        else if (name === "prev")
            step(-1);
        else if (name === "commit")
            commit();
        else if (name === "cancel")
            cancel();
    }

    Connections {
        target: Polkit

        function onCurrentChanged() {
            if (Polkit.current !== null)
                root.cancel();
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("isla-switcher "))
                root.command(event.data.substring(14));
        }
    }

    Connections {
        target: Hyprland.toplevels
        enabled: root.armed

        function onValuesChanged() {
            root.prune();
        }
    }

    // The monitor the switcher shows on went away: it ends and drops its
    // list at once, whatever order its overlay window is torn down in, so
    // no Alt+Tab steps a list nobody can see.
    Connections {
        target: Quickshell
        enabled: root.armed || root.windows.length > 0

        function onScreensChanged() {
            if (!Quickshell.screens.some(s => s.name === root.screen)) {
                root.cancel();
                root.clear();
            }
        }
    }

    Timer {
        id: reveal

        interval: root.showDelay
        // A card that arrived during the show delay wins: the switcher
        // ends instead of taking the keyboard over it.
        onTriggered: {
            if (root.armed && !root.blocked())
                root.shown = true;
            else
                root.cancel();
        }
    }

    Timer {
        id: idle

        interval: root.timeout
        onTriggered: root.cancel()
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: root.flush()
    }
}
