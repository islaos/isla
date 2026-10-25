pragma Singleton

// The monitors as the Display page names them ("Main monitor", "DP-2, 2560x1440, 155 Hz"), and turning them all off.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.state

// The main monitor (IslaState.primaryScreen) first, the rest left to
// right. Modes come from Hyprland's monitor list, refreshed when the page
// opens (refresh()). monitorsOff() waits half a second, so the click or
// key that asked does not wake them at once; Hyprland wakes them on any
// key or pointer motion (misc:key_press_enables_dpms and
// mouse_move_enables_dpms in modules/hyprland.conf).
Singleton {
    id: root

    readonly property var ordinals: ["Main", "Second", "Third", "Fourth"]
    // [{ name: "DP-2", label: "Main monitor", sub: "DP-2, 2560x1440, 155 Hz" }]
    readonly property var list: {
        const all = Hyprland.monitors.values.slice();
        all.sort((a, b) => (b.name === IslaState.primaryScreen) - (a.name === IslaState.primaryScreen) || a.x - b.x);
        return all.map((m, i) => ({
                    name: m.name,
                    label: (ordinals[i] ?? "Other") + " monitor",
                    sub: [m.name, m.width + "x" + m.height, root.rate(m)].filter(s => s !== "").join(", ")
                }));
    }

    function rate(m) {
        const r = m.lastIpcObject?.refreshRate;
        return r ? Math.round(r) + " Hz" : "";
    }

    function refresh() {
        Hyprland.refreshMonitors();
    }

    // Emitted as the monitors go off on Isla's own ask (WallpaperActivity
    // pauses until any input wakes them).
    signal turnedOff

    function monitorsOff() {
        off.restart();
    }

    function label(name) {
        return list.find(m => m.name === name)?.label ?? name;
    }

    Timer {
        id: off

        interval: 500
        onTriggered: {
            Quickshell.execDetached(["hyprctl", "dispatch", "dpms", "off"]);
            root.turnedOff();
        }
    }
}
