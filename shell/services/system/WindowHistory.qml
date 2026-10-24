pragma Singleton

// Hyprland's window focus history, most recent first: kept from its active window events, seeded once from its own focus history.
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Nothing polls: every focus change Hyprland reports (activewindowv2,
// which Quickshell turns into `activeToplevel`) moves that window to the
// front. Windows focused before Isla started rank by the focusHistoryID
// of one `hyprctl clients` read at start (Hyprland.refreshToplevels), and
// windows never focused since come last. Layer surfaces taking the
// keyboard (the switcher itself) leave no window active, which is ignored.
Singleton {
    id: root

    // Window addresses (Hyprland's hex, without 0x), most recent first.
    property var addresses: []
    readonly property int cap: 128

    // Called once at shell start (singletons load on first use).
    function start() {
        Hyprland.refreshToplevels();
        touch(Hyprland.activeToplevel);
    }

    function touch(toplevel) {
        if (!toplevel || !toplevel.address)
            return;
        const a = toplevel.address;
        addresses = [a].concat(addresses.filter(x => x !== a)).slice(0, cap);
    }

    // A sort key: lower is more recent.
    function rank(toplevel) {
        const i = addresses.indexOf(toplevel.address);
        if (i >= 0)
            return i;
        const ipc = toplevel.lastIpcObject;
        const id = ipc && typeof ipc.focusHistoryID === "number" ? ipc.focusHistoryID : 999;
        return cap + id;
    }

    // `toplevels` sorted most recent first (a copy).
    function sorted(toplevels) {
        return toplevels.map(t => ({
                    t: t,
                    r: rank(t)
                })).sort((a, b) => a.r - b.r).map(x => x.t);
    }

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            root.touch(Hyprland.activeToplevel);
        }
    }
}
