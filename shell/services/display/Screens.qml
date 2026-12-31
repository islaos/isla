pragma Singleton

// The monitors as the Display page names them ("Main monitor", "DP-2, 2560x1440, 155 Hz"), the safe mode one reports when its EDID was lost, and turning them all off.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.state
import "../monitors/monitors.js" as Rules

// The main monitor (IslaState.primaryScreen) first, the rest left to
// right. Modes come from Hyprland's monitor list, refreshed when the page
// opens (refresh()). monitorsOff() waits half a second, so the click or
// key that asked does not wake them at once; Hyprland wakes them on any
// key or pointer motion (misc.key_press_enables_dpms and
// mouse_move_enables_dpms in modules/hyprland.lua).
Singleton {
    id: root

    readonly property var labels: [qsTrId("display.screens.mainMonitor"), qsTrId("display.screens.secondMonitor"), qsTrId("display.screens.thirdMonitor"), qsTrId("display.screens.fourthMonitor")]
    // Dev only (isladevmodes): { "DP-4": { availableModes: [...], make,
    // model } } stands in for what hyprctl reports of a monitor, which
    // the sandbox's headless outputs leave nearly empty.
    property var forcedModes: ({})
    // [{ name: "DP-2", label: "Main monitor", sub: "DP-2, 2560x1440, 155 Hz",
    // lost: "" }], `lost` the mode in use ("640x480") of a monitor whose
    // EDID was not read.
    readonly property var list: {
        const all = Hyprland.monitors.values.slice();
        all.sort((a, b) => (b.name === IslaState.primaryScreen) - (a.name === IslaState.primaryScreen) || a.x - b.x);
        return all.map((m, i) => ({
                    name: m.name,
                    label: labels[i] ?? qsTrId("display.screens.otherMonitor"),
                    sub: [m.name, m.width + "x" + m.height, root.rate(m)].filter(s => s !== "").join(", "),
                    lost: m.lastIpcObject ? Rules.lost(root.withModes(m.lastIpcObject)) : ""
                }));
    }

    // A monitor as hyprctl reports it, with the forced fields if any.
    function withModes(o) {
        const forced = forcedModes[o.name];
        return forced ? Object.assign({}, o, forced) : o;
    }

    function rate(m) {
        const r = m.lastIpcObject?.refreshRate;
        return r ? Math.round(r) + " Hz" : ""; // i18n: not text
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
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "disable" })']); // i18n: not text
            root.turnedOff();
        }
    }
}
